pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    property int percentage: 0
    property bool isCharging: false
    property bool isFull: false
    property string status: "Unknown"
    property string timeRemaining: "--"
    property bool isPresent: false
    property int cycleCount: -1

    function _clampPercentage(value) {
        if (isNaN(value))
            return 0;

        return Math.max(0, Math.min(100, value));
    }

    function _formatDuration(hours) {
        if (isNaN(hours) || !isFinite(hours) || hours <= 0)
            return "--";

        var totalMinutes = Math.round(hours * 60);
        var h = Math.floor(totalMinutes / 60);
        var m = totalMinutes % 60;
        if (h <= 0)
            return m + "m";

        if (m <= 0)
            return h + "h";

        return h + "h " + m + "m";
    }

    function _parseAndApply(raw) {
        var lines = raw.trim().split("\n");
        var data = {};
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i];
            var idx = line.indexOf("=");
            if (idx <= 0)
                continue;

            var key = line.slice(0, idx);
            var value = line.slice(idx + 1).trim();
            data[key] = value;
        }

        var present = data.present === "1";
        root.isPresent = present;
        if (!present) {
            root.percentage = 0;
            root.isCharging = false;
            root.isFull = false;
            root.status = "Unknown";
            root.timeRemaining = "--";
            root.cycleCount = -1;
            return;
        }

        var parsedPercentage = parseInt(data.capacity || "0");
        var parsedStatus = data.status || "Unknown";
        var parsedCycle = parseInt(data.cycle_count || "-1");
        var energyNow = parseFloat(data.energy_now || data.charge_now || "0");
        var energyFull = parseFloat(data.energy_full || data.charge_full || "0");
        var powerNow = parseFloat(data.power_now || data.current_now || "0");

        root.percentage = root._clampPercentage(parsedPercentage);
        root.status = parsedStatus;
        root.isCharging = parsedStatus === "Charging";
        root.isFull = parsedStatus === "Full";
        root.cycleCount = isNaN(parsedCycle) ? -1 : parsedCycle;

        if (root.isFull) {
            root.timeRemaining = "Charged";
            return;
        }

        if (powerNow > 0) {
            if (root.isCharging && energyFull > energyNow)
                root.timeRemaining = root._formatDuration((energyFull - energyNow) / powerNow);
            else if (parsedStatus === "Discharging" && energyNow > 0)
                root.timeRemaining = root._formatDuration(energyNow / powerNow);
            else
                root.timeRemaining = "--";
        } else {
            root.timeRemaining = "--";
        }
    }

    function poll() {
        if (!batteryProc.running)
            batteryProc.running = true;
    }

    Component.onCompleted: poll()

    Process {
        id: batteryProc

        command: ["sh", "-c", "bat=\"\"; for b in /sys/class/power_supply/BAT0 /sys/class/power_supply/BAT1 /sys/class/power_supply/BAT*; do [ -d \"$b\" ] || continue; [ -r \"$b/capacity\" ] || continue; bat=\"$b\"; break; done; if [ -z \"$bat\" ]; then echo \"present=0\"; exit 0; fi; echo \"present=1\"; for f in status capacity energy_now energy_full power_now charge_now charge_full current_now cycle_count; do if [ -r \"$bat/$f\" ]; then printf \"%s=%s\\n\" \"$f\" \"$(cat \"$bat/$f\" 2>/dev/null)\"; fi; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._parseAndApply(text);
            }
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.poll()
    }
}
