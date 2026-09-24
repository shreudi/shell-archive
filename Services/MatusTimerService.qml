pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Timer service: countdown timer with negative overrun tracking, +1m extension,
// audio completion alert and notifications.
Item {
    id: root

    // --- Public API ---
    property bool active: false
    property bool overflowing: false
    property int setSeconds: 300 // 5 min default

    property double targetTimestamp: 0
    property double remainingMs: setSeconds * 1000

    readonly property bool isRunning: active
    readonly property real fillProgress: (setSeconds > 0 && !overflowing) ? Math.min(1.0, Math.max(0.0, 1.0 - (Math.ceil(remainingMs / 1000) / setSeconds))) : (overflowing ? 1.0 : 0)
    readonly property real progress: fillProgress
    readonly property bool isNegative: Math.ceil(remainingMs / 1000) < 0
    readonly property string timeString: formatTime(remainingMs)

    // --- Functions ---
    function formatTime(ms) {
        const s = Math.ceil(ms / 1000);
        const absS = Math.abs(s);
        const h = Math.floor(absS / 3600);
        const m = Math.floor((absS % 3600) / 60);
        const secs = absS % 60;
        const sign = s < 0 ? "-" : "";

        if (h > 0)
            return sign + h + ":" + String(m).padStart(2, "0") + ":" + String(secs).padStart(2, "0");
        return sign + String(m).padStart(2, "0") + ":" + String(secs).padStart(2, "0");
    }

    function start() {
        if (setSeconds <= 0)
            return;

        if (remainingMs <= 0 && !overflowing)
            remainingMs = setSeconds * 1000;

        const now = Date.now();
        targetTimestamp = now + remainingMs;
        active = true;
        MatusLogger.log("Timer", "Timer started for " + formatTime(remainingMs));
    }

    function pause() {
        if (!active)
            return;
        active = false;
        MatusLogger.log("Timer", "Timer paused at " + timeString);
    }

    function stop() {
        active = false;
        reset();
        MatusLogger.log("Timer", "Timer stopped and reset");
    }

    function reset() {
        active = false;
        overflowing = false;
        remainingMs = setSeconds * 1000;
    }

    function setDuration(seconds) {
        setSeconds = Math.max(1, seconds);
        reset();
    }

    function addMinute() {
        remainingMs += 60000;
        if (active)
            targetTimestamp += 60000;
        if (remainingMs > 0 && overflowing)
            overflowing = false;
        MatusLogger.log("Timer", "Added 1 minute to timer");
    }

    Timer {
        id: timer

        interval: 100
        repeat: true
        running: root.active
        onTriggered: {
            const now = Date.now();
            root.remainingMs = root.targetTimestamp - now;

            if (root.remainingMs <= 0 && !root.overflowing) {
                root.overflowing = true;
                Quickshell.execDetached(["bash", "-c", "paplay /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || pw-play /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || true"]);
                Quickshell.execDetached(["notify-send", "-a", "Matushell", "-i", "timer", "Timer Finished", "Your " + root.formatTime(root.setSeconds * 1000) + " timer has elapsed!"]);
            }
        }
    }
}
