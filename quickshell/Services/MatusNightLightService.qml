pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Night light (blue light filter) service: supervised by the Go daemon (matus).
// Manages schedule determination, manual overrides, and hyprsunset lifecycle.
Item {
    id: root

    // --- Public API ---
    property bool nightLightEnabled: false
    property bool available: false
    property int currentTemp: 4500
    property string currentMode: "night"
    property bool scheduleOverride: false
    property int retainedCount: 0

    // --- Internal Functions ---
    function syncAndApply() {
        if (!MatusConfig.configLoaded || !MatusDaemonService.isConnected)
            return;

        root.nightLightEnabled = MatusConfig.services.nightLight.enabled;
        MatusDaemonService.send("get_nightlight");
        root.applySettings();
    }

    // --- Public Functions ---
    function retain() {
        root.retainedCount++;
        // Catch up on schedule transitions missed while zero consumers held the timer.
        if (root.retainedCount === 1 && root.nightLightEnabled)
            root.applySettings();
    }

    function release() {
        if (root.retainedCount > 0)
            root.retainedCount--;
    }

    function toggle() {
        if (!root.available)
            return;

        MatusLogger.log("NL", "Toggling night light");
        MatusConfig.services.nightLight.enabled = !MatusConfig.services.nightLight.enabled;
        root.nightLightEnabled = MatusConfig.services.nightLight.enabled;
        root.scheduleOverride = false;
        root.applySettings();
    }

    function enableNow() {
        if (!root.available || !root.nightLightEnabled)
            return;

        MatusLogger.log("NL", "Enable now: on forcing night temperature");
        root.scheduleOverride = true;
        root.currentMode = "night";
        root.currentTemp = MatusConfig.services.nightLight.nightTemp;
        MatusDaemonService.send("set_nightlight", {
            "enabled": true,
            "currentTemp": root.currentTemp,
            "currentMode": "night"
        });
    }

    function clearOverride() {
        if (!root.scheduleOverride)
            return;

        MatusLogger.log("NL", "Enable now: off clearing override");
        root.scheduleOverride = false;
        root.applySettings();
    }

    function applySettings() {
        if (!root.nightLightEnabled) {
            MatusDaemonService.send("set_nightlight", {
                "enabled": false
            });
            return;
        }

        if (!root.scheduleOverride)
            root.currentMode = root.determineMode();

        root.currentTemp = root.getTargetTemp();
        MatusDaemonService.send("set_nightlight", {
            "enabled": true,
            "currentTemp": root.currentTemp,
            "currentMode": root.currentMode
        });
    }

    // --- Internal Functions ---
    function parseTime(str, fallback) {
        var parts = (str || "").split(":");
        return parts.length === 2 ? parseInt(parts[0]) * 60 + parseInt(parts[1]) : fallback;
    }

    function determineMode() {
        var now = new Date();
        var nowMins = now.getHours() * 60 + now.getMinutes();
        var auto = MatusConfig.services.nightLight.autoSchedule;
        var nightMins = root.parseTime(auto ? MatusWeatherService.sunset : MatusConfig.services.nightLight.nightTime, 1080);
        var dayMins = root.parseTime(auto ? MatusWeatherService.sunrise : MatusConfig.services.nightLight.dayTime, 360);

        return (nightMins >= dayMins) ? (nowMins >= nightMins || nowMins < dayMins ? "night" : "day") : (nowMins >= nightMins && nowMins < dayMins ? "night" : "day");
    }

    function getTargetTemp() {
        return root.currentMode === "night" ? MatusConfig.services.nightLight.nightTemp : MatusConfig.services.nightLight.dayTemp;
    }

    Component.onCompleted: {
        root.syncAndApply();
    }

    // --- Listeners & Timers ---
    Timer {
        id: scheduleTimer

        interval: 60000
        repeat: true
        running: root.retainedCount > 0 && root.nightLightEnabled && root.available
        onTriggered: {
            var newMode = root.determineMode();
            if (root.scheduleOverride && newMode === "night") {
                MatusLogger.log("NL", "Scheduled night started, clearing override");
                root.scheduleOverride = false;
            }
            if (newMode !== root.currentMode) {
                MatusLogger.log("NL", "Mode transition: " + root.currentMode + " -> " + newMode);
                root.applySettings();
            }
        }
    }

    Connections {
        function onNightlightReceived(data) {
            if (!data)
                return;

            root.available = data.available ?? false;
            root.nightLightEnabled = data.enabled ?? false;
            root.currentTemp = data.currentTemp || 4500;
            root.currentMode = data.currentMode || "night";
        }

        function onIsConnectedChanged() {
            root.syncAndApply();
        }

        target: MatusDaemonService
    }

    Connections {
        function onConfigLoadedChanged() {
            root.syncAndApply();
        }

        target: MatusConfig
    }

    Connections {
        function onEnabledChanged() {
            if (MatusConfig.configLoaded && root.nightLightEnabled !== MatusConfig.services.nightLight.enabled) {
                root.nightLightEnabled = MatusConfig.services.nightLight.enabled;
                root.applySettings();
            }
        }

        target: MatusConfig.services.nightLight
    }
}
