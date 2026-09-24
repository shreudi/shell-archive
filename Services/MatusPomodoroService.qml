pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Pomodoro timer service: manages focus/break countdown cycles, auto-continue,
// session completion sound and notifications.
Item {
    id: root

    // --- Public API ---
    property bool active: false
    property int mode: 0 // 0: Focus, 1: Break
    property int focusTime: 1500 // 25 min default in seconds
    property int breakTime: 300 // 5 min default in seconds
    property bool autoContinue: false
    property int rotations: 0

    property int duration: mode === 0 ? focusTime : breakTime
    property int remainingTime: duration

    readonly property bool isRunning: active
    readonly property real fillProgress: duration > 0 ? Math.max(0.0, Math.min(1.0, (duration - remainingTime) / duration)) : 0
    readonly property real progress: fillProgress
    readonly property string modeName: mode === 0 ? "Focus" : "Break"
    readonly property string timeString: {
        const h = Math.floor(remainingTime / 3600);
        const m = Math.floor((remainingTime % 3600) / 60);
        const s = remainingTime % 60;
        if (h > 0)
            return h + ":" + String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
    }

    // --- Local State ---
    property double startTimestamp: 0
    property double elapsedMs: 0

    // --- Functions ---
    function start() {
        if (remainingTime <= 0)
            reset();

        if (remainingTime === duration) {
            startTimestamp = Date.now();
        } else {
            startTimestamp = Date.now() - (duration - remainingTime) * 1000;
        }
        active = true;
        MatusLogger.log("Pomo", "Started " + modeName + " session (" + remainingTime + "s left)");
    }

    function pause() {
        active = false;
        MatusLogger.log("Pomo", "Paused " + modeName + " session");
    }

    function stop() {
        active = false;
        reset();
        MatusLogger.log("Pomo", "Stopped and reset " + modeName + " session");
    }

    function reset() {
        active = false;
        duration = mode === 0 ? focusTime : breakTime;
        remainingTime = duration;
        startTimestamp = Date.now();
        elapsedMs = 0;
    }

    function setMode(newMode) {
        mode = newMode;
        active = false;
        reset();
    }

    function setFocusDuration(seconds) {
        focusTime = Math.max(60, seconds);
        if (mode === 0 && !active)
            reset();
    }

    function setBreakDuration(seconds) {
        breakTime = Math.max(60, seconds);
        if (mode === 1 && !active)
            reset();
    }

    function completeSession() {
        active = false;
        const wasFocus = mode === 0;

        Quickshell.execDetached(["bash", "-c", "paplay /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || pw-play /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || true"]);
        Quickshell.execDetached(["notify-send", "-a", "Matushell", "-i", "timer", wasFocus ? "Focus session completed!" : "Break finished!", wasFocus ? "Time for a short break." : "Ready to focus again?"]);

        if (wasFocus) {
            mode = 1;
        } else {
            rotations++;
            mode = 0;
        }
        reset();

        if (autoContinue) {
            start();
        }
    }

    Timer {
        id: tickTimer

        interval: 500
        repeat: true
        running: root.active
        onTriggered: {
            const now = Date.now();
            root.elapsedMs = now - root.startTimestamp;
            const elapsed = Math.floor(root.elapsedMs / 1000);
            if (elapsed >= root.duration) {
                root.completeSession();
            } else {
                const rem = Math.max(0, root.duration - elapsed);
                if (rem !== root.remainingTime)
                    root.remainingTime = rem;
            }
        }
    }
}
