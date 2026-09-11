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
        Fullscreen,
        FullscreenNow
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

        let refreshRate = 60;
        const mon = Hyprland.monitorFor(screenItem);
        if (mon && mon.lastIpcObject && mon.lastIpcObject.refreshRate)
            refreshRate = Math.min(60, Math.round(mon.lastIpcObject.refreshRate));

        if (root.currentMode === ScreenRecorder.Mode.Fullscreen) {
            MatusRecorderService.startFullscreen(monitorName, refreshRate);
        } else if (root.currentMode === ScreenRecorder.Mode.Window && win) {
            MatusRecorderService.startWindow(win.at[0], win.at[1], win.size[0], win.size[1], refreshRate);
        } else {
            MatusRecorderService.startRegion(globalX, globalY, cropWidth, cropHeight, refreshRate);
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

    Connections {
        function onRecordRequested(mode) {
            if (mode === ScreenRecorder.Mode.FullscreenNow)
                MatusRecorderService.startFullscreenNow();
            else
                root.openMode(mode);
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
