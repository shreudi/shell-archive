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
    property string _backlightDevice: ""
    property int _backlightMax: 1
    property string _ddcBus: ""
    property int _pendingDdcValue: 0

    function refresh() {
        if (updating)
            return;
        updating = true;
        if (_backend === "backlight") {
            backlightFile.reload();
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
        if (_backend === "backlight") {
            const raw = Math.round(clamped / 100 * root._backlightMax);
            bctlSetProc.command = ["brightnessctl", "set", String(raw), "--device", root._backlightDevice];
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

        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                if (out.length > 0) {
                    root._backend = "backlight";
                    root._backlightDevice = out;
                    maxBrightnessFile.path = "/sys/class/backlight/" + out + "/max_brightness";
                    backlightFile.path = "/sys/class/backlight/" + out + "/brightness";
                    maxBrightnessFile.reload();
                } else {
                    ddcDetectProc.running = true;
                }
            }
        }
    }

    Process {
        id: ddcDetectProc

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

    FileView {
        id: maxBrightnessFile

        onLoaded: {
            const val = parseInt(text().trim()) || 1;
            root._backlightMax = Math.max(1, val);
            MatusLogger.log("Bri", "Backend: backlight (device: " + root._backlightDevice + ", max: " + root._backlightMax + ")");
            backlightFile.reload();
        }
    }

    FileView {
        id: backlightFile

        onLoaded: {
            const raw = text().trim();
            const value = parseInt(raw) || 0;
            if (root._backlightMax > 0)
                root.brightness = Math.round(value / root._backlightMax * 100);
            root.available = true;
        }
    }

    Timer {
        id: backlightPollTimer

        interval: 3000
        running: root._backend === "backlight"
        repeat: true
        onTriggered: backlightFile.reload()
    }

    Process {
        id: ddcReadProc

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

        onExited: backlightFile.reload()
    }

    Process {
        id: ddcSetProc

        command: ["sh", "-c", "ddcutil setvcp 10 " + root._pendingDdcValue + " --bus " + root._ddcBus + " --noverify 2>/dev/null"]
        onExited: ddcReadProc.running = true
    }

    MatusDebounce {
        id: ddcWriteDebounce

        interval: 200
        onTriggered: ddcSetProc.running = true
    }
}
