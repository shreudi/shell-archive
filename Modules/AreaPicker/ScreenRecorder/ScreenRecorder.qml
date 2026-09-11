pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Modules.AreaPicker.Common

// Screen recorder coordinator: manages live overlay selection (Region, Window, Fullscreen)
// without screen freezing, and triggers MatusRecorderService to capture using gpu-screen-recorder.
Item {
    id: root

    // --- Public API ---
    enum Mode {
        Region,
        Window,
        Fullscreen
    }

    property int currentMode: ScreenRecorder.Mode.Region
    property bool isOpen: false
    property bool closing: false

    // --- Local State ---
    function openMode(mode) {
        if (MatusRecorderService.isRecording) {
            MatusRecorderService.stopRecording();
            return;
        }

        closeFadeTimer.stop();
        root.closing = false;
        root.currentMode = mode;
        if (root.isOpen)
            root.isOpen = false;
        root.isOpen = true;
        if (mode === ScreenRecorder.Mode.Window)
            Hyprland.refreshToplevels();
        MatusLogger.log("Rec", "Opening area picker for recording (mode " + mode + ")");
    }

    function close() {
        if (root.closing)
            return;
        root.closing = true;
        closeFadeTimer.restart();
    }

    function closeInstant() {
        closeFadeTimer.stop();
        root.closing = false;
        root.isOpen = false;
    }

    function confirmSelection(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight, globalX, globalY, win) {
        root.closeInstant();

        if (root.currentMode === ScreenRecorder.Mode.Fullscreen) {
            MatusRecorderService.startFullscreen(monitorName);
        } else if (root.currentMode === ScreenRecorder.Mode.Window && win) {
            MatusRecorderService.startWindow(monitorName, win.at[0], win.at[1], win.size[0], win.size[1]);
        } else {
            // cropWidth/cropHeight arrive scaled to device pixels (the snip crop
            // convention); gsr's -region is slurp-compatible, i.e. logical layout
            // units — so divide the scale back out before handing them over
            const mon = Hyprland.monitorFor(screenItem);
            const scale = (mon && mon.scale) ? mon.scale : 1;
            MatusRecorderService.startRegion(monitorName, globalX, globalY, cropWidth / scale, cropHeight / scale);
        }
    }

    Timer {
        id: closeFadeTimer

        interval: MatusMotion.durationFastEffects + 50
        onTriggered: {
            root.closing = false;
            root.isOpen = false;
        }
    }

    // Fixed 50ms unmap guess before handing off; bump if a capture ever
    // bakes in the closing picker's dim
    Timer {
        id: handoffTimer

        property int mode: 0

        interval: 500
        onTriggered: MatusOverlays.snipRequested(handoffTimer.mode)
    }

    Connections {
        function onRecordRequested(mode) {
            root.openMode(mode);
        }

        // Tool switch (FAB / CC / shortcut): close first, then re-request after
        // our overlays unmap so the snipper's capture starts on a clean screen
        function onSnipRequested(mode) {
            if (!root.isOpen)
                return;
            root.closeInstant();
            handoffTimer.mode = mode;
            handoffTimer.restart();
        }

        function onRecordFullscreenNow() {
            MatusRecorderService.startFullscreenNow();
        }

        target: MatusOverlays
    }

    // Per-screen live overlay (freezeFrame: false)
    Variants {
        model: Quickshell.screens

        AreaPickerOverlay {
            required property var modelData

            screen: modelData
            host: root
            freezeFrame: false
            windowNamespace: "matushell:snip"
            pickerNamespace: "matushell:snippicker"
            onCancelled: root.close()
            onConfirmed: function (screenItem, monitorName, cropX, cropY, cropWidth, cropHeight, globalX, globalY, win) {
                root.confirmSelection(screenItem, monitorName, cropX, cropY, cropWidth, cropHeight, globalX, globalY, win);
            }
        }
    }
}
