pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    property bool wifiEnabled: false
    property string ssid: ""
    property int signal: 0
    property bool connected: false
    property bool updating: false
    property bool ethernetConnected: false
    property string ethernetName: ""
    property string activeWifiDevice: ""

    property var wifiNetworks: []
    property bool isScanning: false
    property int _refCount: 0

    property string _pendingConnectSsid: ""
    signal passwordRequired(string ssid)

    property string _lastWifiState: ""
    property string _lastSsid: ""
    property string _lastSignal: ""

    function refresh() {
        if (updating)
            return;
        updating = true;
        wifiStateProc.running = true;
        wifiInfoProc.running = true;
        ethernetProc.running = true;
        Qt.callLater(() => {
            updating = false;
        });
    }

    function toggleWifi() {
        MatusLogger.log("Net", "Toggling wifi " + (!root.wifiEnabled ? "on" : "off"));
        if (!root.wifiEnabled) {
            setWifi(true);
            return;
        }
        setWifi(false);
    }

    function setWifi(enabled) {
        const value = enabled ? "on" : "off";
        toggleProc.command = ["sh", "-c", "nmcli radio wifi " + value + " 2>/dev/null"];
        toggleProc.running = true;
    }

    function addRef() {
        _refCount++;
        MatusLogger.log("Net", "addRef -> " + _refCount);
        if (_refCount === 1) {
            scanWifi();
        }
    }

    function removeRef() {
        _refCount = Math.max(0, _refCount - 1);
        MatusLogger.log("Net", "removeRef -> " + _refCount);
    }

    function scanWifi() {
        if (isScanning)
            return;
        isScanning = true;
        MatusLogger.log("Net", "Scanning wifi networks");
        scanProc.running = true;
    }

    function connectToWifi(networkSsid) {
        MatusLogger.log("Net", "Connecting to " + networkSsid);
        _pendingConnectSsid = networkSsid;
        connectProc.command = ["sh", "-c", "nmcli device wifi connect " + _shellEscape(networkSsid) + " 2>&1"];
        connectProc.running = true;
    }

    function connectToWifiWithPassword(networkSsid, password) {
        MatusLogger.log("Net", "Connecting to " + networkSsid + " with password");
        connectProc.command = ["sh", "-c", "nmcli device wifi connect " + _shellEscape(networkSsid) + " password " + _shellEscape(password) + " 2>&1"];
        connectProc.running = true;
    }

    function disconnectWifi() {
        MatusLogger.log("Net", "Disconnecting wifi");
        if (!activeWifiDevice) {
            MatusLogger.warn("Net", "No active wifi device to disconnect");
            return;
        }
        disconnectProc.command = ["sh", "-c", "nmcli device disconnect " + _shellEscape(activeWifiDevice) + " 2>&1"];
        disconnectProc.running = true;
    }

    function _shellEscape(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    Component.onCompleted: refresh()

    Process {
        id: wifiStateProc

        command: ["sh", "-c", "nmcli -t -f WIFI g 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                root._lastWifiState = out;
                root.wifiEnabled = out === "enabled";
            }
        }
    }

    Process {
        id: wifiInfoProc

        command: ["sh", "-c", "nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text.trim();
                if (!output) {
                    root.connected = false;
                    root.ssid = "";
                    root.signal = 0;
                    root._lastSsid = "";
                    root._lastSignal = "";
                    return;
                }
                const lines = output.split("\n");
                let activeLine = "";
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (!line)
                        continue;
                    const parts = line.split(":");
                    if (parts[0] === "yes") {
                        activeLine = line;
                        break;
                    }
                }
                if (!activeLine) {
                    root.connected = false;
                    root.ssid = "";
                    root.signal = 0;
                    root._lastSsid = "";
                    root._lastSignal = "0";
                    return;
                }
                const parts = activeLine.split(":");
                const ssidVal = parts[1] || "";
                const signalVal = parseInt(parts[2] || "0");
                root.connected = true;
                root.ssid = ssidVal;
                root.signal = isNaN(signalVal) ? 0 : signalVal;
                root._lastSsid = ssidVal;
                root._lastSignal = parts[2] || "0";
            }
        }
    }

    Process {
        id: ethernetProc

        command: ["sh", "-c", "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text.trim();
                root.ethernetConnected = false;
                root.ethernetName = "";
                root.activeWifiDevice = "";
                if (!output)
                    return;
                const lines = output.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (!line)
                        continue;
                    const parts = line.split(":");
                    if (parts.length < 3)
                        continue;
                    const device = parts[0] || "";
                    const type = parts[1] || "";
                    const state = parts[2] || "";
                    const connection = parts[3] || "";
                    if (type === "ethernet" && state === "connected") {
                        root.ethernetConnected = true;
                        root.ethernetName = connection || device;
                    }
                    if (type === "wifi" && state === "connected") {
                        root.activeWifiDevice = device;
                    }
                }
            }
        }
    }

    Process {
        id: scanProc

        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text.trim();
                const networks = [];
                const seenSsids = new Set();

                if (!output) {
                    root.wifiNetworks = networks;
                    root.isScanning = false;
                    return;
                }

                const lines = output.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (!line)
                        continue;

                    const parts = line.split(":");
                    if (parts.length < 3)
                        continue;

                    const inUse = parts[0] === "*";
                    const networkSsid = parts[1];
                    const signalVal = parseInt(parts[2] || "0");
                    const security = parts[3] || "";

                    if (!networkSsid || seenSsids.has(networkSsid))
                        continue;

                    seenSsids.add(networkSsid);
                    networks.push({
                        "ssid": networkSsid,
                        "signal": isNaN(signalVal) ? 0 : signalVal,
                        "secured": security !== "" && security !== "--",
                        "active": inUse
                    });
                }

                networks.sort((a, b) => {
                    if (a.active !== b.active)
                        return a.active ? -1 : 1;
                    return b.signal - a.signal;
                });

                root.wifiNetworks = networks;
                root.isScanning = false;
                MatusLogger.log("Net", "Scan complete: " + networks.length + " networks");
            }
        }
        onExited: function () {
            root.isScanning = false;
        }
    }

    Process {
        id: connectProc

        stdout: StdioCollector {
            onStreamFinished: {
                const result = this.text.trim();
                MatusLogger.log("Net", "Connect result: " + result);
                if (result.includes("Secrets were required") || result.includes("no secret") || result.includes("Not authorized")) {
                    const ssid = root._pendingConnectSsid;
                    root._pendingConnectSsid = "";
                    if (ssid)
                        root.passwordRequired(ssid);
                }
                root.refresh();
                root.scanWifi();
            }
        }
        onExited: function () {
            root.refresh();
        }
    }

    Process {
        id: disconnectProc

        stdout: StdioCollector {
            onStreamFinished: {
                MatusLogger.log("Net", "Disconnect result: " + this.text.trim());
                root.refresh();
            }
        }
        onExited: function () {
            root.refresh();
        }
    }

    Timer {
        id: scanTimer

        interval: 10000
        repeat: true
        running: root._refCount > 0
        onTriggered: root.scanWifi()
    }

    Timer {
        id: refreshTimer

        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: toggleProc

        stdout: StdioCollector {
            onStreamFinished: root.refresh()
        }
        onExited: root.refresh()
    }

}
