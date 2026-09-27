pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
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

    readonly property real progress: duration > 0 ? Math.max(0.0, Math.min(1.0, (duration - remainingTime) / duration)) : 0
    readonly property string modeName: mode === 0 ? "Focus" : "Break"
    readonly property string timeString: MatusTime.formatClock(remainingTime)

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

    function skip() {
        active = false;
        if (mode === 0) {
            mode = 1;
        } else {
            rotations++;
            mode = 0;
        }
        reset();
        MatusLogger.log("Pomo", "Skipped to " + modeName + " session");
    }

    function completeSession() {
        active = false;
        const wasFocus = mode === 0;

        MatusSoundService.play("complete");
        MatusSoundService.play("complete");
        MatusNotificationService.sendNotificationActions("", wasFocus ? "Focus session completed!" : "Break finished!", wasFocus ? "Time for a short break." : "Ready to focus again?", false, "Pomodoro", [["start", wasFocus ? "Start break" : "Start focus"], ["view", "View"], ["dismiss", "Dismiss"]], key => {
            if (key === "start")
                root.start();
            else if (key === "view")
                MatusOverlays.toggleDashboard("clock", null);
        });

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

        interval: 1000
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
