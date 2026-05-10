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

    function refresh() {
        if (updating)
            return;
        MatusLogger.log("Bri", "Refreshing");
        updating = true;
        brightnessReadProc.running = true;
        Qt.callLater(() => {
            updating = false;
        });
    }

    function setBrightness(percent) {
        const clamped = Math.max(1, Math.min(100, percent));
        MatusLogger.log("Bri", "Setting brightness to " + clamped + "%");
        brightnessSetProc.command = ["sh", "-c", "brightnessctl set " + clamped + "% 2>/dev/null"];
        brightnessSetProc.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: brightnessReadProc

        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                const value = parseInt(out || "0");
                if (!isNaN(value)) {
                    root.brightness = value;
                    root.available = true;
                    MatusLogger.log("Bri", "Refreshed: brightness=" + value + "%");
                } else {
                    root.available = false;
                }
            }
        }
    }

    Process {
        id: brightnessSetProc

        stdout: StdioCollector {
            onStreamFinished: root.refresh()
        }
        onExited: root.refresh()
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
