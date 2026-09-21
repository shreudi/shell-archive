pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Display brightness service: managed by the Go daemon (matus).
// Handles asdbctl, ddcutil (with rate-limiting/debouncing), and sysfs backlight.
Item {
    id: root

    // --- Public API ---
    property int brightness: 0
    property bool available: false
    property string backend: "none"
    property bool _osdSuppressed: false

    // --- Public Functions ---
    function suppressOsd() {
        root._osdSuppressed = true;
        osdSuppressTimer.restart();
    }

    function setBrightness(percent) {
        const clamped = Math.max(1, Math.min(100, percent));
        if (Math.round(root.brightness) === clamped)
            return;

        root.brightness = clamped;
        MatusLogger.log("Bri", "Setting brightness to " + clamped + "% (" + root.backend + ")");
        MatusDaemonService.send("set_brightness", {
            "percent": clamped
        });
    }

    Component.onCompleted: {
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_display");
    }

    // --- Listeners & Timers ---
    Timer {
        id: osdSuppressTimer

        interval: 500
        onTriggered: root._osdSuppressed = false
    }

    Connections {
        function onMessageReceived(type, data) {
            if (type !== "display" || !data)
                return;

            root.available = data.available ?? false;
            root.backend = data.backend || "none";
            root.brightness = data.brightness ?? 0;
            MatusLogger.log("Bri", "Display state: " + root.brightness + "% (" + root.backend + ")");
        }

        target: MatusDaemonService
    }

    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                MatusDaemonService.send("get_display");
        }

        target: MatusDaemonService
    }
}
