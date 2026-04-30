pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string wifiName: ""
    property int wifiSignalStrength: 0
    property bool isWifiEnabled: false
    property bool isWifiConnected: false
    property bool isWired: false
    property string wiredName: ""
    property string networkIcon: "network_off"

    signal networkChanged()

    Component.onCompleted: {
        _refreshWifi()
        _refreshWired()
    }

    Process {
        id: wifiProc
        command: ["nmcli", "-t", "-f", "active,ssid,signal", "dev", "wifi"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                root.isWifiConnected = false
                root.wifiName = ""
                root.wifiSignalStrength = 0

                for (const line of lines) {
                    const parts = line.split(":")
                    if (parts.length >= 3 && parts[0] === "yes") {
                        root.isWifiConnected = true
                        root.wifiName = parts[1] || ""
                        root.wifiSignalStrength = parseInt(parts[2]) || 0
                        break
                    }
                }

                _updateIcon()
                root.networkChanged()
            }
        }
    }

    Process {
        id: wifiEnabledProc
        command: ["nmcli", "-t", "-f", "wifi", "general", "status"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.isWifiEnabled = text.trim() === "enabled"
            }
        }
    }

    Process {
        id: wiredProc
        command: ["nmcli", "-t", "-f", "STATE,TYPE,DEVICE", "con", "show", "--active"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                root.isWired = false
                root.wiredName = ""

                for (const line of lines) {
                    const parts = line.split(":")
                    if (parts.length >= 3 && parts[1] === "ethernet") {
                        root.isWired = true
                        root.wiredName = parts[2] || ""
                        break
                    }
                }

                _updateIcon()
                root.networkChanged()
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            _refreshWifi()
            _refreshWired()
        }
    }

    function _refreshWifi() {
        wifiProc.running = true
        wifiEnabledProc.running = true
    }

    function _refreshWired() {
        wiredProc.running = true
    }

    function _updateIcon() {
        if (isWired) {
            networkIcon = "lan"
        } else if (isWifiConnected) {
            if (wifiSignalStrength >= 80) networkIcon = "signal_wifi_4_bar"
            else if (wifiSignalStrength >= 60) networkIcon = "network_wifi_3_bar"
            else if (wifiSignalStrength >= 40) networkIcon = "network_wifi_2_bar"
            else if (wifiSignalStrength >= 20) networkIcon = "network_wifi_1_bar"
            else networkIcon = "network_wifi_0_bar"
        } else if (isWifiEnabled) {
            networkIcon = "network_wifi_0_bar"
        } else {
            networkIcon = "network_off"
        }
    }

    function toggleWifi() {
        const cmd = isWifiEnabled ? ["nmcli", "radio", "wifi", "off"] : ["nmcli", "radio", "wifi", "on"]
        toggleProc.command = cmd
        toggleProc.running = true
    }

    Process {
        id: toggleProc
        running: false
        onExited: {
            _refreshWifi()
        }
    }

    function rescan() {
        rescanProc.running = true
    }

    Process {
        id: rescanProc
        command: ["nmcli", "dev", "wifi", "rescan"]
        running: false
        onExited: {
            _refreshWifi()
        }
    }
}
