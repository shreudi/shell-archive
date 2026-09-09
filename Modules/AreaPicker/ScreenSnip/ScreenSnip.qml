pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core

// Screen snipper host: coordinates the per-screen freeze-frame overlays and
// the post-capture chain (crop -> clipboard -> notify -> thumbnail).
// Consumes MatusOverlays.snipRequested to immediately capture the screen.
// Instantiated directly from shell.qml, it hosts its own windows and is not
// part of the unified shell surface.
Item {
    id: root

    // --- Public API ---
    enum Mode {
        Region,
        Window,
        Fullscreen,
        FullscreenNow
    }

    readonly property string snipDir: "/tmp/matushell-snip"
    readonly property string cropPath: root.snipDir + "/crop.png"
    property int currentMode: ScreenSnip.Mode.Region
    property bool snipOpen: false
    property bool closing: false

    // --- Local State ---
    property var lastSnipScreen: null
    property bool previewOpen: false
    property int snipEpoch: 0

    function openMode(mode) {
        closeFadeTimer.stop();
        root.closing = false;
        root.currentMode = mode;
        if (root.snipOpen) {
            if (mode === ScreenSnip.Mode.Window)
                Hyprland.refreshToplevels();
            return;
        }
        root.snipOpen = true;
        if (mode === ScreenSnip.Mode.Window)
            Hyprland.refreshToplevels();
        MatusLogger.log("Snip", "Opening snipper (mode " + mode + ")");
    }

    // Cancel path: fade overlays out, then end the session.
    function close() {
        if (root.closing)
            return;
        root.closing = true;
        closeFadeTimer.restart();
    }

    // Confirm path: no fade — capture speed matters, the shutter covers it.
    function closeInstant() {
        closeFadeTimer.stop();
        root.closing = false;
        root.snipOpen = false;
    }

    // Selection confirmed by an overlay: native-pixel rect relative to that
    // screen's freeze-frame ppm. Shutter sound, then crop + clipboard + toast;
    // the thumbnail opens when the chain exits.
    function confirmSnip(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight) {
        root.lastSnipScreen = screenItem;
        const ppm = root.snipDir + "/" + monitorName + ".ppm";
        root.closeInstant();
        MatusLogger.log("Snip", "Capturing " + monitorName + " " + cropWidth + "x" + cropHeight + "+" + cropX + "+" + cropY);
        Quickshell.execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"]);
        captureChain.command = ["bash", "-c", "mkdir -p '" + root.snipDir + "' && touch '" + root.snipDir + "/.suppress_clipboard_notif' && magick '" + ppm + "' -crop " + cropWidth + "x" + cropHeight + "+" + cropX + "+" + cropY + " +repage png:'" + root.cropPath + "' && wl-copy --type image/png < '" + root.cropPath + "' && notify-send -a 'ScreenSnip' -i 'file://" + root.cropPath + "' -h 'string:image-path:file://" + root.cropPath + "' -t 4000 'Screenshot copied' 'Copied to clipboard'"];
        captureChain.running = true;
    }

    function dismissPreview() {
        root.previewOpen = false;
    }

    // Direct fullscreen capture without opening picker overlays.
    function snipFullscreenDirect() {
        if (root.snipOpen)
            root.closeInstant();

        let targetScreen = null;
        let monName = "";

        const focusedMon = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.monitor : null;
        if (focusedMon) {
            monName = focusedMon.name;
            for (let i = 0; i < Quickshell.screens.length; i++) {
                const s = Quickshell.screens[i];
                const m = Hyprland.monitorFor(s);
                if (m && m.name === monName) {
                    targetScreen = s;
                    break;
                }
            }
        }

        if (!targetScreen && Quickshell.screens.length > 0) {
            targetScreen = Quickshell.screens[0];
            const m = Hyprland.monitorFor(targetScreen);
            monName = m ? m.name : (targetScreen.name || "");
        }

        root.lastSnipScreen = targetScreen;
        MatusLogger.log("Snip", "Immediate fullscreen capture on " + monName);
        Quickshell.execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"]);

        const grimCmd = monName !== "" ? ("grim -o '" + monName + "' '" + root.cropPath + "'") : ("grim '" + root.cropPath + "'");
        captureChain.command = ["bash", "-c", "mkdir -p '" + root.snipDir + "' && touch '" + root.snipDir + "/.suppress_clipboard_notif' && " + grimCmd + " && wl-copy --type image/png < '" + root.cropPath + "' && notify-send -a 'ScreenSnip' -i 'file://" + root.cropPath + "' -h 'string:image-path:file://" + root.cropPath + "' -t 4000 'Screenshot copied' 'Copied to clipboard'"];
        captureChain.running = true;
    }

    function saveSnip() {
        const saveDir = Quickshell.env("HOME") + "/Pictures/Screenshots";
        const fileName = "screenshot-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH.mm.ss") + ".png";
        root.previewOpen = false;
        Quickshell.execDetached(["bash", "-c", "mkdir -p '" + saveDir + "' && cp '" + root.cropPath + "' '" + saveDir + "/" + fileName + "' && notify-send -a 'ScreenSnip' -i 'file://" + saveDir + "/" + fileName + "' -h 'string:image-path:file://" + saveDir + "/" + fileName + "' -t 4000 'Screenshot saved' 'Saved to: " + saveDir + "/" + fileName + "'"]);
    }

    function editSnip() {
        // swappy reads the crop directly — keep the file alive, skip cleanup.
        root.previewOpen = false;
        Quickshell.execDetached(["swappy", "-f", root.cropPath]);
    }

    function deleteSnip() {
        root.previewOpen = false;
        Quickshell.execDetached(["bash", "-c", "wl-copy --clear && rm -f '" + root.cropPath + "'"]);
    }

    onCurrentModeChanged: {
        if (root.snipOpen && root.currentMode === ScreenSnip.Mode.Window)
            Hyprland.refreshToplevels();
    }

    // Cancel fade: overlays animate over MatusMotion.durationFastEffects; the
    // buffer keeps the fade from being cut short by the session teardown.
    Timer {
        id: closeFadeTimer

        interval: MatusMotion.durationFastEffects + 50
        onTriggered: {
            root.closing = false;
            root.snipOpen = false;
        }
    }

    Connections {
        function onSnipRequested(mode) {
            if (mode === ScreenSnip.Mode.FullscreenNow)
                root.snipFullscreenDirect();
            else
                root.openMode(mode);
        }

        target: MatusOverlays
    }

    // Capture chain (crop -> clipboard -> toast)
    Process {
        id: captureChain

        onExited: function (code) {
            if (code !== 0) {
                MatusLogger.error("Snip", "capture chain failed (exit " + code + ")");
                return;
            }
            root.snipEpoch++;
            root.previewOpen = true;
        }
    }

    SnipThumbnail {
        previewOpen: root.previewOpen
        snipEpoch: root.snipEpoch
        cropPath: root.cropPath
        screen: root.lastSnipScreen
        onSaveRequested: root.saveSnip()
        onEditRequested: root.editSnip()
        onDeleteRequested: root.deleteSnip()
        onDismissRequested: root.dismissPreview()
    }

    // One overlay per screen, only freezes its own monitor before mapping.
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
