pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Modules.AreaPicker.Common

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

    readonly property string snipDir: (Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") : "/tmp") + "/matushell/snip"
    readonly property string cropPath: root.snipDir + "/crop.png"
    readonly property alias isOpen: root.snipOpen
    property int currentMode: ScreenSnip.Mode.Region
    property bool snipOpen: false
    property bool closing: false

    // --- Local State ---
    property bool initialized: false
    property var lastSnipScreen: null
    property bool previewOpen: false
    property int snipEpoch: 0
    // Native crop dimensions from snip_done
    property int snipWidth: 0
    property int snipHeight: 0

    function openMode(mode) {
        root.initialized = true
        closeFadeTimer.stop()
        root.closing = false
        root.currentMode = mode
        if (root.snipOpen) {
            // Reopen during the close fade (snipOpen is still true while the
            // fade runs): force a full re-arm so the reset + fresh capture
            // happens instead of early-returning on the stale session.
            root.snipOpen = false
        }
        root.snipOpen = true
        // Hold the exact frame the overlays freeze
        MatusDaemonService.send("snip_arm", {})
        if (mode === ScreenSnip.Mode.Window)
            Hyprland.refreshToplevels()
        MatusLogger.log("Snip", "Opening snipper (mode " + mode + ")")
    }

    // Cancel path: fade overlays out, then end the session.
    function close() {
        if (root.closing)
            return
        root.closing = true
        closeFadeTimer.restart()
    }

    // Confirm path: no fade — capture speed matters, the shutter covers it.
    function closeInstant() {
        closeFadeTimer.stop()
        root.closing = false
        root.snipOpen = false
        root.initialized = false
    }

    // Selection confirmed by an overlay: native-pixel rect relative to that
    // screen's freeze-frame. Shutter sound, then native Go screencopy + crop;
    // the thumbnail opens when snip_done arrives from daemon.
    function confirmSnip(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight) {
        root.lastSnipScreen = screenItem
        MatusLogger.log("Snip", "Capturing " + monitorName + " " + cropWidth + "x" + cropHeight + "+" + cropX + "+" + cropY)
        MatusSoundService.play("screen-capture")
        // Sent before closeInstant: a frozen crop reads the held frame and can
        // never race the overlay teardown into the shot.
        MatusDaemonService.send("snip_region", {
            "monitor": monitorName,
            "x": cropX,
            "y": cropY,
            "width": cropWidth,
            "height": cropHeight,
            "copy": false,
            "frozen": true
        })
        root.closeInstant()
    }

    function dismissPreview() {
        root.previewOpen = false
    }

    // Direct fullscreen capture without opening picker overlays.
    function snipFullscreenDirect() {
        if (root.snipOpen) {
            root.closeInstant()
            MatusDaemonService.send("snip_disarm", {})
        }

        let targetScreen = null
        let monName = ""

        const focusedMon = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.monitor : null
        if (focusedMon) {
            monName = focusedMon.name
            for (let i = 0; i < Quickshell.screens.length; i++) {
                const s = Quickshell.screens[i]
                const m = Hyprland.monitorFor(s)
                if (m && m.name === monName) {
                    targetScreen = s
                    break
                }
            }
        }

        if (!targetScreen && Quickshell.screens.length > 0) {
            targetScreen = Quickshell.screens[0]
            const m = Hyprland.monitorFor(targetScreen)
            monName = m ? m.name : (targetScreen.name || "")
        }

        root.lastSnipScreen = targetScreen
        root.initialized = true
        MatusLogger.log("Snip", "Immediate fullscreen capture on " + monName)
        MatusSoundService.play("screen-capture")
        MatusDaemonService.send("snip_fullscreen", {
            "monitor": monName,
            "copy": false
        })
    }

    function saveSnip() {
        const saveDir = Quickshell.env("HOME") + "/Pictures/Screenshots";
        const fileName = "screenshot-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH.mm.ss") + ".png"
        const savedPath = saveDir + "/" + fileName
        // Actionable toast: View opens the image, Folder opens its directory.
        // Spawn first: execDetached forks on the QML thread to not block UI
        Quickshell.execDetached([
            "bash", "-c",
            "mkdir -p \"$1\" && cp \"$2\" \"$3\" && choice=$(notify-send -a 'ScreenSnip' -i \"file://$3\" -h \"string:image-path:file://$3\" -A 'view=View' -A 'folder=Folder' -t 6000 'Screenshot saved' \"$4\"); case \"$choice\" in view) xdg-open \"$3\" ;; folder) xdg-open \"$1\" ;; esac",
            "_", saveDir, root.cropPath, savedPath, fileName
        ])
        // Linger a beat so the save visibly completes before the slide-out.
        saveDismissTimer.restart()
    }

    function copySnip() {
        Quickshell.execDetached([
            "bash", "-c",
            "wl-copy --type image/png < \"$1\"",
            "_", root.cropPath
        ])
        saveDismissTimer.restart()
    }

    function editSnip() {
        // swappy reads the crop directly keep the file alive, skip cleanup.
        // Spawn before dismissing: same fork-stall reasoning as saveSnip.
        Quickshell.execDetached(["swappy", "-f", root.cropPath])
        root.previewOpen = false
    }

    // Destroy-on-close: re-arm the preview window on the next capture.
    onPreviewOpenChanged: {
        if (root.previewOpen)
            thumbnailLoader.active = true
    }

    // Cancel fade: overlays animate over MatusMotion.durationFastEffects; the
    // buffer keeps the fade from being cut short by the session teardown.
    Timer {
        id: closeFadeTimer

        interval: MatusMotion.durationFastEffects + 50
        onTriggered: {
            root.closing = false
            root.snipOpen = false
            root.initialized = false
            MatusDaemonService.send("snip_disarm", {})
        }
    }

    // Post-save linger: the thumbnail stays up a beat after the save spawns.
    Timer {
        id: saveDismissTimer

        interval: MatusMotion.durationDefaultSpatial + 50
        onTriggered: root.previewOpen = false
    }

    Connections {
        function onSnipRequested(mode) {
            if (mode === ScreenSnip.Mode.FullscreenNow)
                root.snipFullscreenDirect()
            else
                root.openMode(mode)
        }

        // Tool switch (FAB / CC / shortcut): get out of the way instantly; the
        // switch owner re-requests the other tool after our overlays unmap
        function onRecordRequested(mode) {
            if (!root.snipOpen)
                return
            root.closeInstant()
            MatusDaemonService.send("snip_disarm", {})
        }

        function onPickColor() {
            if (!root.snipOpen)
                return
            // No disarm here: ColorPicker.open() re-arms immediately and the
            // store-overwrite releases our holds. A disarm could land after
            // that arm (handler order is undefined) and wipe the new frames.
            root.closeInstant()
        }

        target: MatusOverlays
    }

    Connections {
        function onMessageReceived(type, data) {
            if (type !== "snip_done" || !data)
                return
            root.snipEpoch++
            root.snipWidth = data.width || 0
            root.snipHeight = data.height || 0
            root.previewOpen = true
            // Capture consumed its hold; release the other monitors' frames —
            // unless a fast re-trigger already re-armed a newer session.
            if (!root.snipOpen)
                MatusDaemonService.send("snip_disarm", {})
        }

        target: MatusDaemonService
    }

    // Destroy-on-close: the preview window exists only while a capture is
    // shown or animating out (the thumbnail emits closeFinished when its hide
    // animation completes).
    LazyLoader {
        id: thumbnailLoader

        active: false

        SnipThumbnail {
            previewOpen: root.previewOpen
            snipEpoch: root.snipEpoch
            snipWidth: root.snipWidth
            snipHeight: root.snipHeight
            cropPath: root.cropPath
            screen: root.lastSnipScreen

            onSaveRequested: root.saveSnip()
            onCopyRequested: root.copySnip()
            onEditRequested: root.editSnip()
            onDismissRequested: root.dismissPreview()
            onCloseFinished: thumbnailLoader.active = false
        }
    }

    Connections {
        function onSleepRequested() {
            root.closeInstant()
            root.previewOpen = false
            root.initialized = false
            MatusDaemonService.send("snip_disarm", {})
        }

        function onLockRequested() {
            root.closeInstant()
            root.previewOpen = false
            root.initialized = false
            MatusDaemonService.send("snip_disarm", {})
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                root.closeInstant()
                root.previewOpen = false
                root.initialized = false
                MatusDaemonService.send("snip_disarm", {})
            }
        }

        target: MatusIdleService
    }

    // One overlay per screen, only freezes its own monitor before mapping.
    Variants {
        model: root.initialized ? Quickshell.screens : []

        AreaPickerOverlay {
            required property var modelData

            screen: modelData
            host: root
            freezeFrame: true
            windowNamespace: "matushell:snip"
            onCancelled: root.close()
            onConfirmed: function (screenItem, monitorName, cropX, cropY, cropWidth, cropHeight) {
                root.confirmSnip(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight)
            }
        }
    }
}
