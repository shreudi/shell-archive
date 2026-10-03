pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

// Shared clock-face time formatting for the timer/pomodoro services.
// Stopwatch keeps its own formatter (centiseconds display diverges).
QtObject {
    // h:mm:ss above one hour, mm:ss below — expects non-negative seconds;
    // callers own any sign handling.
    function formatClock(totalSeconds) {
        const s = Math.floor(totalSeconds);
        const h = Math.floor(s / 3600);
        const m = String(Math.floor((s % 3600) / 60)).padStart(2, "0");
        const sec = String(s % 60).padStart(2, "0");
        return (h > 0 ? h + ":" : "") + m + ":" + sec;
    }
}
