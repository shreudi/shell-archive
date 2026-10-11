pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services

// Color picker host: coordinates per-screen magnifier overlays and dispatches
// 1-pixel color sampling to the Go daemon (matus).
// Triggered via MatusOverlays.pickColor. Instantiated in shell.qml.
Item {
    id: root

    // --- Public API ---
    readonly property alias isOpen: root.pickerOpen
    property bool pickerOpen: false
    property bool closing: false
    property bool initialized: false

    // --- Public Functions ---
    function open() {
        closeFadeTimer.stop();
        root.closing = false;
        root.initialized = true;
        if (root.pickerOpen)
            root.pickerOpen = false;

        root.pickerOpen = true;
        // Hold the frames pick_color samples from during this session.
        MatusDaemonService.send("snip_arm", {});
        MatusLogger.log("Pick", "Opening color picker");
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
        root.pickerOpen = false;
        root.initialized = false;
    }

    function confirmPick(screenItem, monitorName, pixelX, pixelY) {
        MatusLogger.log("Pick", "Sampling color on " + monitorName + " at (" + pixelX + ", " + pixelY + ")");
        MatusSoundService.play("color-picker");
        // Sent before closeInstant: a frozen sample reads the held frame and
        // matches the loupe pixel exactly.
        MatusDaemonService.send("pick_color", {
            "monitor": monitorName,
            "x": pixelX,
            "y": pixelY,
            "copy": true,
            "frozen": true
        });
        root.closeInstant();
    }

    // --- Listeners & Timers ---
    Timer {
        id: closeFadeTimer

        interval: MatusMotion.durationFastEffects + 50
        onTriggered: {
            root.closing = false;
            root.pickerOpen = false;
            root.initialized = false;
            MatusDaemonService.send("snip_disarm", {});
        }
    }

    Connections {
        function onPickColor() {
            root.open();
        }

        // Tool switch / other overlay triggers: close instantly.
        function onSnipRequested() {
            if (root.pickerOpen)
                root.closeInstant();
        }

        function onRecordRequested() {
            if (root.pickerOpen)
                root.closeInstant();
            MatusDaemonService.send("snip_disarm", {});
        }

        target: MatusOverlays
    }

    Connections {
        function onMessageReceived(type, data) {
            if (type !== "color_picked" || !data)
                return;

            const hex = data.hex || "";
            MatusLogger.log("Pick", "Color picked: " + hex);
            MatusOverlays.showTextOsd("palette", "Copied " + hex);
            // Sample consumed its hold; release the other monitors' frames —
            // unless a fast re-pick already re-armed a newer session.
            if (!root.pickerOpen)
                MatusDaemonService.send("snip_disarm", {});
        }

        target: MatusDaemonService
    }

    Connections {
        function onSleepRequested() {
            root.closeInstant();
            root.initialized = false;
            MatusDaemonService.send("snip_disarm", {});
        }

        function onLockRequested() {
            root.closeInstant();
            root.initialized = false;
            MatusDaemonService.send("snip_disarm", {});
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                root.closeInstant();
                root.initialized = false;
                MatusDaemonService.send("snip_disarm", {});
            }
        }

        target: MatusIdleService
    }

    // Per-screen color picker overlays
    Variants {
        model: root.initialized ? Quickshell.screens : []

        ColorPickerOverlay {
            required property var modelData

            screen: modelData
            host: root
            onCancelled: root.close()
            onConfirmed: function (screenItem, monitorName, pixelX, pixelY) {
                root.confirmPick(screenItem, monitorName, pixelX, pixelY);
            }
        }
    }
}
