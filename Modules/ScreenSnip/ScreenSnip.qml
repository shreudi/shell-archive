pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Screen snipper host: coordinates the per-screen freeze-frame overlays and
// the post-capture chain (crop -> clipboard -> notify). Opened via the
// MatusOverlays.snipRequested signal (shortcut, quick action, ...).
Item {
    id: root

    // --- Public API ---
    enum Mode {
        Region,
        Window,
        Fullscreen
    }

    // ponytail: fixed temp path — a personal single-user shell, per-user
    // collision needs $XDG_RUNTIME_DIR plumbing if it ever matters.
    readonly property string snipDir: "/tmp/matushell-snip"
    readonly property string cropPath: root.snipDir + "/crop.png"
    property int currentMode: ScreenSnip.Mode.Region
    property bool snipOpen: false

    // --- Local State ---
    property var lastSnipScreen: null

    function openMode(mode) {
        if (root.snipOpen) {
            root.currentMode = mode;
            return;
        }
        root.currentMode = mode;
        root.snipOpen = true;
        MatusLogger.log("Snip", "Opening snipper (mode " + mode + ")");
    }

    function close() {
        root.snipOpen = false;
    }

    // Selection confirmed by an overlay: native-pixel rect relative to that
    // screen's freeze-frame ppm. Shutter sound, then crop + clipboard + toast.
    function confirmSnip(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight) {
        root.lastSnipScreen = screenItem;
        const ppm = root.snipDir + "/" + monitorName + ".ppm";
        root.close();
        MatusLogger.log("Snip", "Capturing " + monitorName + " " + cropWidth + "x" + cropHeight + "+" + cropX + "+" + cropY);
        Quickshell.execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"]);
        Quickshell.execDetached(["bash", "-c", "magick '" + ppm + "' -crop " + cropWidth + "x" + cropHeight + "+" + cropX + "+" + cropY + " +repage png:'" + root.cropPath + "' && wl-copy < '" + root.cropPath + "' && notify-send -i camera-photo -t 4000 'Screenshot copied' 'Copied to clipboard'"]);
    }

    Component.onCompleted: {
        MatusOverlays.snip = root;
    }

    Connections {
        function onSnipRequested(mode) {
            root.openMode(mode);
        }

        target: MatusOverlays
    }

    // One overlay per screen — each freezes its own monitor before mapping.
    Variants {
        model: Quickshell.screens

        SnipOverlay {
            required property var modelData

            screen: modelData
            host: root
            onCancelled: root.close()
            onSnipped: function (screenItem, monitorName, cropX, cropY, cropWidth, cropHeight) {
                root.confirmSnip(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight);
            }
        }
    }
}
