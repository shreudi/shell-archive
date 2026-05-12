pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    property bool nightLightEnabled: false
    property bool available: false
    property int currentTemp: MatusConfig.nightLightNightTemp
    property string currentMode: "night"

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
    }

    function applySettings() {
        MatusLogger.log("NL", "Applying settings: night=" + MatusConfig.nightLightNightTemp + "K@" + MatusConfig.nightLightNightTime + " day=" + MatusConfig.nightLightDayTemp + "K@" + MatusConfig.nightLightDayTime);
        if (!root.nightLightEnabled)
            return;

        var targetTemp = _getTargetTemp();
        if (targetTemp !== root.currentTemp)
            _restartWithTemp(targetTemp);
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
        root.currentMode = _determineMode();
        root.currentTemp = _getTargetTemp();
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
        hyprsunsetProc.running = false;
        restartTimer.start();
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
                restartTimer.start();
        }
    }

    Process {
        id: hyprsunsetProc
    }

    Timer {
        id: restartTimer

        interval: 300
        onTriggered: {
            hyprsunsetProc.command = ["hyprsunset", "--temperature", root.currentTemp.toString()];
            hyprsunsetProc.running = true;
            MatusLogger.log("NL", "Started hyprsunset at " + root.currentTemp + "K (mode: " + root.currentMode + ")");
        }
    }

    Timer {
        id: scheduleTimer

        interval: 60000
        repeat: true
        running: root.nightLightEnabled && root.available
        onTriggered: {
            var newMode = _determineMode();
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
                MatusLogger.warn("NL", "Process died unexpectedly, restarting");
                _startNightLight();
            }
        }
    }
}
