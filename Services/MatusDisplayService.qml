pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

Item {
    id: root

    property int brightness: 0
    property bool available: false
    // Same purpose as MatusAudioService._osdSuppressed — see that file for docs.
    property bool _osdSuppressed: false

    property string _backend: "none"
    property string _backlightDevice: ""
    property int _backlightMax: 1
    property string _ddcBus: ""
    property bool _appleDisplayPresent: false
    property int _queuedDdcValue: -1

    function suppressOsd() {
        root._osdSuppressed = true;
        osdSuppressTimer.restart();
    }

    function setBrightness(percent) {
        const clamped = Math.max(1, Math.min(100, percent));
        if (Math.round(root.brightness) === clamped)
            return;

        root.brightness = clamped;
        MatusLogger.log("Bri", "Setting brightness to " + clamped + "% (" + _backend + ")");

        if (_backend === "asdbctl") {
            Quickshell.execDetached(["asdbctl", "set", String(clamped)]);
        } else if (_backend === "ddcutil") {
            if (ddcRateTimer.running) {
                root._queuedDdcValue = clamped;
                return;
            }
            Quickshell.execDetached(["ddcutil", "-b", _ddcBus, "setvcp", "10", String(clamped)]);
            ddcRateTimer.restart();
        } else if (_backend === "backlight") {
            Quickshell.execDetached(["brightnessctl", "s", clamped + "%"]);
        }
    }

    Component.onCompleted: {
        asdbDetectProc.running = true;
    }

    // --- Step 1: asdbctl detection (Apple Studio Display) ---

    Process {
        id: asdbDetectProc

        command: ["sh", "-c", "asdbctl get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                if (out.length > 0 && /^\d+$/.test(out)) {
                    root._backend = "asdbctl";
                    root._appleDisplayPresent = true;
                    const val = parseInt(out);
                    root.brightness = Math.round(val * 100 / 101);
                    root.available = true;
                    MatusLogger.log("Bri", "Backend: asdbctl (Apple Studio Display, brightness: " + root.brightness + "%)");
                } else {
                    ddcDetectProc.running = true;
                }
            }
        }
    }

    // --- Step 2: ddcutil detection (external DDC/CI monitors) ---

    Process {
        id: ddcDetectProc

        command: ["ddcutil", "detect", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                const output = text.trim();
                const displays = output.split("\n\n").filter(d => d.startsWith("Display "));
                if (displays.length > 0) {
                    const display = displays[0];
                    const busMatch = display.match(/I2C bus:\s*\/dev\/i2c-([0-9]+)/);
                    const connectorMatch = display.match(/DRM connector:\s+(.*)/);
                    if (busMatch) {
                        root._backend = "ddcutil";
                        root._ddcBus = busMatch[1];
                        const connector = connectorMatch ? connectorMatch[1] : "unknown";
                        MatusLogger.log("Bri", "Backend: ddcutil (bus: " + root._ddcBus + ", connector: " + connector + ")");
                        ddcReadProc.running = true;
                    } else {
                        backlightDetectProc.running = true;
                    }
                } else {
                    backlightDetectProc.running = true;
                }
            }
        }
    }

    Process {
        id: ddcReadProc

        command: ["ddcutil", "-b", root._ddcBus, "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                const parts = out.split(/\s+/);
                const cur = parseInt(parts[3] || "0");
                const max = parseInt(parts[4] || "100");
                if (!isNaN(cur) && !isNaN(max) && max > 0) {
                    root.brightness = Math.round(cur / max * 100);
                    root.available = true;
                    MatusLogger.log("Bri", "DDC initial brightness: " + cur + "/" + max + " = " + root.brightness + "%");
                } else {
                    root.available = false;
                }
            }
        }
    }

    Timer {
        id: ddcRateTimer

        interval: 500
        onTriggered: {
            if (root._queuedDdcValue >= 0) {
                Quickshell.execDetached(["ddcutil", "-b", root._ddcBus, "setvcp", "10", String(root._queuedDdcValue)]);
                root._queuedDdcValue = -1;
                restart();
            }
        }
    }

    // --- Step 3: backlight detection (internal/laptop backlights) ---

    Process {
        id: backlightDetectProc

        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                if (out.length > 0) {
                    root._backend = "backlight";
                    root._backlightDevice = out;
                    maxBrightnessFile.path = "/sys/class/backlight/" + out + "/max_brightness";
                    backlightFile.path = "/sys/class/backlight/" + out + "/brightness";
                    maxBrightnessFile.reload();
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

        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const raw = text().trim();
            const value = parseInt(raw) || 0;
            if (root._backlightMax > 0)
                root.brightness = Math.round(value / root._backlightMax * 100);
            root.available = true;
        }
    }

    Timer {
        id: osdSuppressTimer

        interval: 500
        onTriggered: root._osdSuppressed = false
    }
}
