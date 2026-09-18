pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

Item {
    id: root

    property bool nightLightEnabled: false
    property bool available: false
    property int currentTemp: 4500
    property string currentMode: "night"
    property int _pendingTemp: -1
    property bool _pendingRestart: false
    property int _crashCount: 0
    property int _maxCrashRetries: 5
    property bool scheduleOverride: false

    function toggle() {
        if (!available)
            return;

        MatusLogger.log("NL", "Toggling night light");
        MatusConfig.services.nightLight.enabled = !MatusConfig.services.nightLight.enabled;
        root.nightLightEnabled = MatusConfig.services.nightLight.enabled;
        if (root.nightLightEnabled)
            _startNightLight();
        else
            _stopNightLight();
        root.scheduleOverride = false;
    }

    function enableNow() {
        if (!available || !root.nightLightEnabled)
            return;

        MatusLogger.log("NL", "Enable now: on forcing night temperature");
        root.scheduleOverride = true;
        root.currentMode = "night";
        root.currentTemp = MatusConfig.services.nightLight.nightTemp;
        _restartWithTemp(root.currentTemp);
    }

    function clearOverride() {
        if (!root.scheduleOverride)
            return;

        MatusLogger.log("NL", "Enable now: off clearing override");
        root.scheduleOverride = false;
        root.currentMode = _determineMode();
        var targetTemp = _getTargetTemp();
        if (targetTemp !== root.currentTemp)
            _restartWithTemp(targetTemp);
    }

    function applySettings() {
        if (!root.nightLightEnabled)
            return;

        // Re-evaluate mode so schedule flips (auto <-> manual) apply immediately
        root.currentMode = _determineMode();
        var targetTemp = _getTargetTemp();
        if (targetTemp !== root.currentTemp) {
            root._pendingTemp = targetTemp;
            debounceTimer.start();
        }
    }

    // "HH:mm" → minutes since midnight, NaN when absent/invalid
    function _parseTime(str) {
        var parts = str.split(":");
        return parts.length === 2 ? parseInt(parts[0]) * 60 + parseInt(parts[1]) : NaN;
    }

    function _determineMode() {
        var now = new Date();
        var nowMins = now.getHours() * 60 + now.getMinutes();
        var auto = MatusConfig.services.nightLight.autoSchedule;
        var nightMins = _parseTime(auto ? MatusWeatherService.sunset : MatusConfig.services.nightLight.nightTime);
        var dayMins = _parseTime(auto ? MatusWeatherService.sunrise : MatusConfig.services.nightLight.dayTime);

        // Fixed fallback while weather is unavailable
        if (isNaN(nightMins))
            nightMins = 18 * 60;
        if (isNaN(dayMins))
            dayMins = 6 * 60;

        if (nightMins >= dayMins)
            return (nowMins >= nightMins || nowMins < dayMins) ? "night" : "day";
        else
            return (nowMins >= nightMins && nowMins < dayMins) ? "night" : "day";
    }

    function _getTargetTemp() {
        return root.currentMode === "night" ? MatusConfig.services.nightLight.nightTemp : MatusConfig.services.nightLight.dayTemp;
    }

    function _startNightLight() {
        if (root.scheduleOverride) {
            root.currentMode = "night";
        } else {
            root.currentMode = _determineMode();
        }
        root.currentTemp = _getTargetTemp();
        root._crashCount = 0;
        hyprsunsetProc.command = ["hyprsunset", "--temperature", root.currentTemp.toString()];
        hyprsunsetProc.running = true;
        MatusLogger.log("NL", "Started hyprsunset at " + root.currentTemp + "K (mode: " + root.currentMode + ")");
    }

    function _stopNightLight() {
        hyprsunsetProc.running = false;
        MatusLogger.log("NL", "Stopped hyprsunset");
    }

    function _restartWithTemp(temp) {
        root.currentTemp = temp;
        root.currentMode = _determineMode();
        root._pendingRestart = true;
        hyprsunsetProc.running = false;
    }

    Component.onCompleted: {
        checkProc.running = true;
    }

    Process {
        id: checkProc

        command: ["sh", "-c", "command -v hyprsunset >/dev/null 2>&1 || echo 'NOT_FOUND'; pgrep -x hyprsunset >/dev/null 2>&1 && echo 'ALREADY_RUNNING'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = this.text.trim();
                if (out.indexOf("NOT_FOUND") !== -1) {
                    root.available = false;
                    MatusLogger.log("NL", "Hyprsunset not found");
                    return;
                }
                root.available = true;
                root.nightLightEnabled = MatusConfig.services.nightLight.enabled;
                MatusLogger.log("NL", "Hyprsunset available");
                if (out.indexOf("ALREADY_RUNNING") !== -1) {
                    killExistingProc.running = true;
                } else if (root.nightLightEnabled) {
                    _startNightLight();
                }
            }
        }
    }

    Process {
        id: killExistingProc

        command: ["pkill", "-x", "hyprsunset"]
        onExited: {
            MatusLogger.log("NL", "Killed existing hyprsunset, taking over management");
            if (root.nightLightEnabled)
                _startNightLight();
        }
    }

    Process {
        id: hyprsunsetProc

        onExited: {
            if (root._pendingRestart) {
                root._pendingRestart = false;
                hyprsunsetProc.command = ["hyprsunset", "--temperature", root.currentTemp.toString()];
                hyprsunsetProc.running = true;
                MatusLogger.log("NL", "Restarted hyprsunset at " + root.currentTemp + "K");
            } else if (root.nightLightEnabled) {
                if (root._crashCount >= root._maxCrashRetries) {
                    MatusLogger.warn("NL", "Max retries reached (" + root._crashCount + "), stopping night light");
                    root.nightLightEnabled = false;
                    MatusConfig.services.nightLight.enabled = false;
                    return;
                }
                root._crashCount++;
                MatusLogger.warn("NL", "Process exited unexpectedly, restarting (attempt " + root._crashCount + "/" + root._maxCrashRetries + ")");
                _startNightLight();
            }
        }
    }

    MatusDebounce {
        id: debounceTimer

        interval: 600
        onTriggered: {
            if (root._pendingTemp >= 0) {
                MatusLogger.log("NL", "Debounce fired, restarting at " + root._pendingTemp + "K");
                _restartWithTemp(root._pendingTemp);
                root._pendingTemp = -1;
            }
        }
    }

    Timer {
        id: scheduleTimer

        interval: 60000
        repeat: true
        running: root.nightLightEnabled && root.available
        onTriggered: {
            var newMode = _determineMode();
            if (root.scheduleOverride && newMode === "night") {
                MatusLogger.log("NL", "Scheduled night started, clearing override");
                root.scheduleOverride = false;
            }
            if (newMode !== root.currentMode) {
                MatusLogger.log("NL", "Mode transition: " + root.currentMode + " -> " + newMode);
                root.currentMode = newMode;
                var targetTemp = _getTargetTemp();
                if (targetTemp !== root.currentTemp)
                    _restartWithTemp(targetTemp);
            }
        }
    }
}
