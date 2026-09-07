pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Screen snipper host: coordinates the per-screen freeze-frame overlays and
// the post-capture chain (crop -> clipboard -> notify -> thumbnail). Owns the
// snip entry flow: consumes MatusOverlays.snipRequested, closes any open
// shell panels first (via the MatusOverlays.panelsHost registry) so they
// aren't frozen into the capture, then opens after the close animation
// settles. Instantiated directly from shell.qml — it hosts its own windows
// and is not part of the unified shell surface.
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
    // True while overlays fade out (cancel path); input is dead and a new
    // openMode() call cancels the fade instead of fighting it.
    property bool closing: false

    // Mode handed to the snipper once open panels finish closing.
    property int pendingSnipMode: 0

    // --- Local State ---
    property var lastSnipScreen: null

    // Hyprland client boxes for window mode, floating windows sorted first.
    property var windowList: []

    // Thumbnail state: previewOpen flips once the crop chain exits; snipEpoch
    // cache-busts the preview Image across snips (same crop path every time).
    property bool previewOpen: false
    property int snipEpoch: 0

    function openMode(mode) {
        closeFadeTimer.stop();
        root.closing = false;
        if (root.snipOpen) {
            root.currentMode = mode;
            return;
        }
        root.currentMode = mode;
        root.snipOpen = true;
        root.fetchWindows();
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

    function fetchWindows() {
        windowFetch.running = true;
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
        captureChain.command = ["bash", "-c", "magick '" + ppm + "' -crop " + cropWidth + "x" + cropHeight + "+" + cropX + "+" + cropY + " +repage png:'" + root.cropPath + "' && wl-copy < '" + root.cropPath + "' && notify-send -i camera-photo -t 4000 'Screenshot copied' 'Copied to clipboard'"];
        captureChain.running = true;
    }

    function dismissPreview() {
        root.previewOpen = false;
    }

    function saveSnip() {
        const saveDir = Quickshell.env("HOME") + "/Pictures/Screenshots";
        const fileName = "screenshot-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH.mm.ss") + ".png";
        root.previewOpen = false;
        Quickshell.execDetached(["bash", "-c", "mkdir -p '" + saveDir + "' && cp '" + root.cropPath + "' '" + saveDir + "/" + fileName + "' && notify-send -i camera-photo -t 4000 'Screenshot saved' 'Saved to: " + saveDir + "/" + fileName + "'"]);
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

    // Cancel fade: overlays animate over motionDurationFastEffects; the
    // buffer keeps the fade from being cut short by the session teardown.
    Timer {
        id: closeFadeTimer

        interval: Theming.motionDurationFastEffects + 50
        onTriggered: {
            root.closing = false;
            root.snipOpen = false;
        }
    }

    // Snip entry point: shortcuts and the QuickActions widget both emit
    // MatusOverlays.snipRequested. Open panels must close first so they
    // aren't baked into the freeze-frame; the close animation needs a short
    // delay.
    Timer {
        id: panelCloseDelay

        interval: 300
        onTriggered: root.openMode(root.pendingSnipMode)
    }

    Connections {
        function onSnipRequested(mode) {
            const panels = MatusOverlays.panelsHost;
            if (!panels || !panels.anyPanelOpen()) {
                root.openMode(mode);
                return;
            }
            panels.closeAllPanels();
            root.pendingSnipMode = mode;
            panelCloseDelay.restart();
        }

        target: MatusOverlays
    }

    // One-shot client enumeration for window mode.
    Process {
        id: windowFetch

        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const clients = JSON.parse(this.text).filter(function (client) {
                        return client.mapped !== false;
                    });
                    // Floating first so hover containment prefers them.
                    clients.sort(function (a, b) {
                        return (b.floating === true) - (a.floating === true);
                    });
                    root.windowList = clients;
                } catch (e) {
                    MatusLogger.warn("Snip", "failed to parse hyprctl clients: " + e);
                    root.windowList = [];
                }
            }
        }
        onExited: function (code) {
            if (code !== 0)
                MatusLogger.warn("Snip", "hyprctl clients query failed (window mode degraded)");
        }
    }

    // Capture chain (crop -> clipboard -> toast); its exit opens the thumbnail.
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
