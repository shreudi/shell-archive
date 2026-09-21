pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Power profile management service: backed by the Go daemon (matus) via system D-Bus.
Item {
    id: root

    // --- Public API ---
    property string activeProfile: "balanced"
    property var availableProfiles: ["balanced"]
    property bool available: false
    property string backend: "none"

    // --- Public Functions ---
    function setProfile(profile) {
        if (!root.available || root.backend === "none")
            return;
        if (root.availableProfiles.indexOf(profile) < 0)
            return;

        MatusLogger.log("Pow", "Setting profile to " + profile + " (" + root.backend + ")");
        root.activeProfile = profile;
        MatusDaemonService.send("set_power_profile", {
            "profile": profile
        });
    }

    Component.onCompleted: {
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_power_profile");
    }

    // --- Listeners ---
    Connections {
        function onMessageReceived(type, data) {
            if (type !== "power" || !data)
                return;

            root.available = data.available ?? false;
            root.backend = data.backend || "none";
            root.activeProfile = data.activeProfile || "balanced";
            root.availableProfiles = data.availableProfiles || [root.activeProfile];
            MatusLogger.log("Pow", "Power state: " + root.activeProfile + " (" + root.backend + ")");
        }

        target: MatusDaemonService
    }

    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                MatusDaemonService.send("get_power_profile");
        }

        target: MatusDaemonService
    }
}
