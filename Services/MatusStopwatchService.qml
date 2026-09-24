pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Stopwatch service: high-precision stopwatch with lap recording, split times,
// and fastest/slowest lap detection.
Item {
    id: root

    // --- Public API ---
    property bool active: false
    property double elapsedMs: 0
    property double currentLapMs: 0
    property var laps: [] // [{ lapNum, lapMs, totalMs }]
    property int fastestLapIndex: -1
    property int slowestLapIndex: -1

    readonly property string timeString: formatTime(elapsedMs)
    readonly property string currentLapTimeString: formatTime(currentLapMs)

    // --- Local State ---
    property double startTimestamp: 0
    property double lastLapTimestamp: 0
    property double accumulatedMs: 0
    property double accumulatedLapMs: 0

    // --- Functions ---
    function formatTime(ms) {
        if (ms < 0)
            ms = 0;
        const totalCs = Math.floor(ms / 10);
        const cs = String(totalCs % 100).padStart(2, "0");
        const s = Math.floor(ms / 1000);
        const secs = String(s % 60).padStart(2, "0");
        const mins = Math.floor(s / 60);

        if (mins >= 60) {
            const h = Math.floor(mins / 60);
            const m = String(mins % 60).padStart(2, "0");
            return h + ":" + m + ":" + secs + "." + cs;
        }
        return String(mins).padStart(2, "0") + ":" + secs + "." + cs;
    }

    function start() {
        const now = Date.now();
        startTimestamp = now;
        lastLapTimestamp = now;
        active = true;
        MatusLogger.log("Stopw", "Stopwatch started");
    }

    function pause() {
        if (!active)
            return;
        active = false;
        accumulatedMs = elapsedMs;
        accumulatedLapMs = currentLapMs;
        MatusLogger.log("Stopw", "Stopwatch paused at " + timeString);
    }

    function reset() {
        active = false;
        accumulatedMs = 0;
        accumulatedLapMs = 0;
        elapsedMs = 0;
        currentLapMs = 0;
        startTimestamp = 0;
        lastLapTimestamp = 0;
        laps = [];
        fastestLapIndex = -1;
        slowestLapIndex = -1;
        MatusLogger.log("Stopw", "Stopwatch reset");
    }

    function lap() {
        if (!active)
            return;
        const currentLaps = root.laps.slice();
        currentLaps.push({
            lapNum: currentLaps.length + 1,
            lapMs: currentLapMs,
            totalMs: elapsedMs
        });
        root.laps = currentLaps;

        const now = Date.now();
        lastLapTimestamp = now;
        accumulatedLapMs = 0;
        currentLapMs = 0;

        // Recalculate fastest and slowest laps if we have at least 2 laps
        if (root.laps.length >= 2) {
            let min = Infinity;
            let max = -1;
            let minIdx = -1;
            let maxIdx = -1;
            for (let i = 0; i < root.laps.length; i++) {
                if (root.laps[i].lapMs < min) {
                    min = root.laps[i].lapMs;
                    minIdx = i;
                }
                if (root.laps[i].lapMs > max) {
                    max = root.laps[i].lapMs;
                    maxIdx = i;
                }
            }
            fastestLapIndex = minIdx;
            slowestLapIndex = maxIdx;
        } else {
            fastestLapIndex = -1;
            slowestLapIndex = -1;
        }
        MatusLogger.log("Stopw", "Lap " + root.laps.length + " recorded: " + formatTime(currentLaps[currentLaps.length - 1].lapMs));
    }

    Timer {
        id: frameTimer

        interval: 33 // ~30 fps update
        repeat: true
        running: root.active
        onTriggered: {
            const now = Date.now();
            root.elapsedMs = root.accumulatedMs + (now - root.startTimestamp);
            root.currentLapMs = root.accumulatedLapMs + (now - root.lastLapTimestamp);
        }
    }
}
