pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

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
        MatusConfig.nightLightEnabled = !MatusConfig.nightLightEnabled;
        root.nightLightEnabled = MatusConfig.nightLightEnabled;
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
        root.currentTemp = MatusConfig.nightLightNightTemp;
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

        var targetTemp = _getTargetTemp();
        if (targetTemp !== root.currentTemp) {
            root._pendingTemp = targetTemp;
            debounceTimer.start();
        }
    }

    function _determineMode() {
        var now = new Date();
        var nowMins = now.getHours() * 60 + now.getMinutes();
        var nightParts = MatusConfig.nightLightNightTime.split(":");
        var nightMins = parseInt(nightParts[0]) * 60 + parseInt(nightParts[1]);
        var dayParts = MatusConfig.nightLightDayTime.split(":");
        var dayMins = parseInt(dayParts[0]) * 60 + parseInt(dayParts[1]);

        if (nightMins >= dayMins)
            return (nowMins >= nightMins || nowMins < dayMins) ? "night" : "day";
        else
            return (nowMins >= nightMins && nowMins < dayMins) ? "night" : "day";
    }

    function _getTargetTemp() {
        return root.currentMode === "night" ? MatusConfig.nightLightNightTemp : MatusConfig.nightLightDayTemp;
    }

    function _startNightLight() {
        if (root.scheduleOverride) {
            root.currentMode = "night";
        } else {
            root.currentMode = _determineMode();
        }
        root.currentTemp = _getTargetTemp();
        hyprsunsetProc.command = ["hyprsunset", "--temperature", root.currentTemp.toString()];
        hyprsunsetProc.running = true;
        root._crashCount = 0;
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
                root.nightLightEnabled = MatusConfig.nightLightEnabled;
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

    Timer {
        interval: 10000
        running: root.available && root.nightLightEnabled
        repeat: true
        onTriggered: {
            if (!hyprsunsetProc.running && root.nightLightEnabled) {
                if (root._crashCount >= root._maxCrashRetries) {
                    MatusLogger.warn("NL", "Max retries reached (" + root._crashCount + "), stopping night light");
                    root.nightLightEnabled = false;
                    MatusConfig.nightLightEnabled = false;
                    return;
                }
                root._crashCount++;
                MatusLogger.warn("NL", "Process died unexpectedly, restarting (attempt " + root._crashCount + "/" + root._maxCrashRetries + ")");
                _startNightLight();
            }
        }
    }
}
