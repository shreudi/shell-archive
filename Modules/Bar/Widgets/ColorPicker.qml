import QtQuick
import Quickshell.Io
import qs.Core
import qs.Components

MatusIconButton {
    id: root

    function pickColor() {
        if (pickerProc.running)
            return ;

        pickerProc.running = true;
    }

    iconName: "colorize"
    // Slightly smaller than standard iconCircleSize to fit the bar
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
    onClicked: root.pickColor()

    Connections {
        function onPickColor() {
            root.pickColor();
        }

        target: MatusOverlays
    }

    // hyprpicker: -a autocopies the picked color to the clipboard (wl-clipboard),
    // -l outputs lowercase hex, and prints the hex to stdout for OSD feedback.
    Process {
        id: pickerProc

        running: false
        command: ["hyprpicker", "-a", "-l"]

        stdout: StdioCollector {
            id: pickerCollector
        }

        onExited: function(exitCode) {
            var hex = pickerCollector.text.trim();
            // Escape/cancel exits non-zero or with no output — skip feedback.
            if (exitCode !== 0 || hex.length === 0) {
                MatusLogger.log("Pick", "Cancelled (exit " + exitCode + ")");
                return ;
            }

            MatusLogger.log("Pick", "Picked " + hex);
            MatusOverlays.showTextOsd("palette", "Copied " + hex);
        }
    }
}
