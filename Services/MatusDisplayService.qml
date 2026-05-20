pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    property int brightness: 0
    property bool available: false
    property bool updating: false

    property string _backend: "none"
    property string _ddcBus: ""
    property int _pendingDdcValue: 0

    function refresh() {
        if (updating)
            return;
        updating = true;
        if (_backend === "brightnessctl") {
            bctlReadProc.running = true;
        } else if (_backend === "ddcutil") {
            ddcReadProc.running = true;
        }
        Qt.callLater(() => {
            updating = false;
        });
    }

    function setBrightness(percent) {
        const clamped = Math.max(1, Math.min(100, percent));
        root.brightness = clamped;
        MatusLogger.log("Bri", "Setting brightness to " + clamped + "% (" + _backend + ")");
        if (_backend === "brightnessctl") {
            // Using 'sh -c' to ensure it works on all monitors
            bctlSetProc.command = ["sh", "-c", "brightnessctl set " + clamped + "% 2>/dev/null"];
            bctlSetProc.running = true;
        } else if (_backend === "ddcutil") {
            _pendingDdcValue = clamped;
            ddcWriteDebounce.restart();
        }
    }

    Component.onCompleted: {
        detectBackendProc.running = true;
    }

    Process {
        id: detectBackendProc

        // Using 'sh -c' to ensure it works on all monitors
        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                if (out.length > 0) {
                    root._backend = "brightnessctl";
                    MatusLogger.log("Bri", "Backend: brightnessctl (backlight: " + out + ")");
                    root.refresh();
                } else {
                    ddcDetectProc.running = true;
                }
            }
        }
    }

    Process {
        id: ddcDetectProc

        // Using 'sh -c' to ensure it works on all monitors
        command: ["sh", "-c", "ddcutil detect --brief 2>/dev/null | grep 'I2C bus' | head -1 | grep -o '[0-9]*$'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                if (/^\d+$/.test(out)) {
                    root._backend = "ddcutil";
                    root._ddcBus = out;
                    MatusLogger.log("Bri", "Backend: ddcutil (bus: " + out + ")");
                    root.refresh();
                } else {
                    root._backend = "none";
                    root.available = false;
                    MatusLogger.log("Bri", "No brightness backend found");
                }
            }
        }
    }

    Process {
        id: bctlReadProc

        // Using 'sh -c' to ensure it works on all monitors
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | grep -v 'leds' | head -1 | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                const value = parseInt(out || "0");
                if (!isNaN(value) && value > 0) {
                    root.brightness = value;
                    root.available = true;
                } else {
                    root.available = false;
                }
            }
        }
    }

    Process {
        id: ddcReadProc

        // Using 'sh -c' to ensure it works on all monitors
        command: ["sh", "-c", "ddcutil getvcp 10 --bus " + root._ddcBus + " --brief 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                const parts = out.split(/\s+/);
                const value = parseInt(parts[3] || "0");
                if (!isNaN(value) && parts.length >= 5) {
                    root.brightness = value;
                    root.available = true;
                } else {
                    root.available = false;
                }
            }
        }
    }

    Process {
        id: bctlSetProc

        stdout: StdioCollector {
            onStreamFinished: root.refresh()
        }
        onExited: {
            root.refresh();
            pollTimer.restart();
        }
    }

    Process {
        id: ddcSetProc

        command: ["sh", "-c", "ddcutil setvcp 10 " + root._pendingDdcValue + " --bus " + root._ddcBus + " --noverify 2>/dev/null"]
        onExited: {
            root.refresh();
            pollTimer.restart();
        }
    }

    MatusDebounce {
        id: ddcWriteDebounce

        interval: 200
        onTriggered: ddcSetProc.running = true
    }

    Timer {
        id: pollTimer

        interval: root._backend === "ddcutil" ? 5000 : 3000
        running: root.available
        repeat: true
        onTriggered: root.refresh()
    }
}
