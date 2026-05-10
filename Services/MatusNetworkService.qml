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

    property var wifiNetworks: []
    property bool isScanning: false
    property int _refCount: 0

    property string _lastWifiState: ""
    property string _lastSsid: ""
    property string _lastSignal: ""

    function refresh() {
        if (updating)
            return;
        MatusLogger.log("Net", "Refreshing");
        updating = true;
        wifiStateProc.running = true;
        wifiInfoProc.running = true;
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
            scanTimer.running = true;
        }
    }

    function removeRef() {
        _refCount = Math.max(0, _refCount - 1);
        MatusLogger.log("Net", "removeRef -> " + _refCount);
        if (_refCount === 0) {
            scanTimer.running = false;
        }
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
        connectProc.command = ["sh", "-c", "nmcli device wifi connect '" + networkSsid.replace(/'/g, "'\\''") + "' 2>&1"];
        connectProc.running = true;
    }

    function disconnectWifi() {
        MatusLogger.log("Net", "Disconnecting wifi");
        disconnectProc.running = true;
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

        command: ["sh", "-c", "nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null | head -n 1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = this.text.trim();
                if (!line) {
                    root.connected = false;
                    root.ssid = "";
                    root.signal = 0;
                    root._lastSsid = "";
                    root._lastSignal = "";
                    return;
                }

                const parts = line.split(":");
                const isActive = parts[0] === "yes";
                const ssidVal = parts[1] || "";
                const signalVal = parseInt(parts[2] || "0");

                root.connected = isActive;
                if (isActive) {
                    root.ssid = ssidVal;
                    root.signal = isNaN(signalVal) ? 0 : signalVal;
                    root._lastSsid = ssidVal;
                    root._lastSignal = parts[2] || "0";
                    MatusLogger.log("Net", "Updated: ssid=" + ssidVal + " signal=" + root.signal + "%");
                } else {
                    root.ssid = "";
                    root.signal = 0;
                    root._lastSsid = "";
                    root._lastSignal = "0";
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
                MatusLogger.log("Net", "Connect result: " + this.text.trim());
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

        command: ["sh", "-c", "nmcli device disconnect wlan0 2>&1 || nmcli device disconnect wlp2s0 2>&1"]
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
        onTriggered: root.scanWifi()
    }

    Timer {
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
