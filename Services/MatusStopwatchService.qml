pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Stopwatch service: high-precision stopwatch driven by wall-clock
// timestamps, so elapsed time stays correct across suspend/resume.
Item {
    id: root

    // --- Public API ---
    property bool active: false
    property double elapsedMs: 0

    readonly property string timeString: formatTime(elapsedMs)

    // --- Local State ---
    property double startTimestamp: 0
    property double accumulatedMs: 0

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
        startTimestamp = Date.now();
        active = true;
        MatusLogger.log("Stopw", "Stopwatch started");
    }

    function pause() {
        if (!active)
            return;
        active = false;
        accumulatedMs = elapsedMs;
        MatusLogger.log("Stopw", "Stopwatch paused at " + timeString);
    }

    function reset() {
        active = false;
        accumulatedMs = 0;
        elapsedMs = 0;
        startTimestamp = 0;
        MatusLogger.log("Stopw", "Stopwatch reset");
    }

    Timer {
        id: frameTimer

        interval: 33 // ~30 fps update
        repeat: true
        running: root.active
        onTriggered: {
            const now = Date.now();
            root.elapsedMs = root.accumulatedMs + (now - root.startTimestamp);
        }
    }
}
