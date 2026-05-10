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
                const ssid = parts[1] || "";
                const signal = parseInt(parts[2] || "0");

                root.connected = isActive;
                if (isActive) {
                    root.ssid = ssid;
                    root.signal = isNaN(signal) ? 0 : signal;
                    root._lastSsid = ssid;
                    root._lastSignal = parts[2] || "0";
                    MatusLogger.log("Net", "Updated: ssid=" + ssid + " signal=" + root.signal + "%");
                } else {
                    root.ssid = "";
                    root.signal = 0;
                    root._lastSsid = "";
                    root._lastSignal = "0";
                }
            }
        }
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
