pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Pomodoro timer service: manages focus/break countdown cycles, auto-continue,
// session completion sound and notifications, and persists state in MatusState.
Item {
    id: root

    // --- Public API ---
    property bool active: false
    property bool finished: false
    property int mode: 0 // 0: Focus, 1: Break
    property int focusTime: 1500 // 25 min default in seconds
    property int breakTime: 300 // 5 min default in seconds
    property bool autoContinue: false
    property int rotations: 0

    readonly property int duration: mode === 0 ? focusTime : breakTime
    property int remainingTime: duration

    readonly property real progress: duration > 0 ? Math.max(0.0, Math.min(1.0, (duration - remainingTime) / duration)) : 0
    readonly property string modeName: mode === 0 ? "Focus" : "Break"
    readonly property string timeString: MatusTime.formatClock(remainingTime)

    // --- Local State ---
    property double startTimestamp: 0
    property double targetTimestamp: 0
    property double elapsedMs: 0
    property bool restoringState: false

    // --- Functions ---
    function loadFromState() {
        restoringState = true;
        if (MatusState.pomodoroFocusTime > 0)
            focusTime = MatusState.pomodoroFocusTime;
        if (MatusState.pomodoroBreakTime > 0)
            breakTime = MatusState.pomodoroBreakTime;
        autoContinue = MatusState.pomodoroAutoContinue;
        mode = MatusState.pomodoroMode;
        rotations = MatusState.pomodoroRotations;

        if (MatusState.pomodoroFinished) {
            finished = true;
            active = false;
            remainingTime = 0;
            restoringState = false;
            return;
        }

        if (MatusState.pomodoroActive && MatusState.pomodoroTargetTimestamp > 0) {
            const now = Date.now();
            const remMs = MatusState.pomodoroTargetTimestamp - now;
            if (remMs > 0) {
                targetTimestamp = MatusState.pomodoroTargetTimestamp;
                remainingTime = Math.ceil(remMs / 1000);
                startTimestamp = targetTimestamp - (duration * 1000);
                active = true;
                restoringState = false;
                MatusLogger.log("Pomo", "Resumed " + modeName + " session from state (" + remainingTime + "s left)");
                return;
            } else if (remMs > -300000) {
                restoringState = false;
                completeSession();
                return;
            } else {
                restoringState = false;
                reset();
                return;
            }
        }

        if (MatusState.pomodoroRemainingTime > 0 && MatusState.pomodoroRemainingTime <= duration) {
            remainingTime = MatusState.pomodoroRemainingTime;
        } else {
            remainingTime = duration;
        }
        restoringState = false;
    }

    function saveState() {
        if (!MatusState.stateLoaded || restoringState)
            return;
        MatusState.pomodoroFocusTime = focusTime;
        MatusState.pomodoroBreakTime = breakTime;
        MatusState.pomodoroAutoContinue = autoContinue;
        MatusState.pomodoroMode = mode;
        MatusState.pomodoroRotations = rotations;
        MatusState.pomodoroRemainingTime = remainingTime;
        MatusState.pomodoroActive = active;
        MatusState.pomodoroTargetTimestamp = active ? targetTimestamp : 0;
        MatusState.pomodoroFinished = finished;
    }

    function start() {
        if (finished) {
            advanceAndStart();
            return;
        }
        if (remainingTime <= 0)
            reset();

        const now = Date.now();
        targetTimestamp = now + (remainingTime * 1000);
        startTimestamp = targetTimestamp - (duration * 1000);
        active = true;
        finished = false;
        saveState();
        MatusLogger.log("Pomo", "Started " + modeName + " session (" + remainingTime + "s left)");
    }

    function pause() {
        if (!active)
            return;
        active = false;
        targetTimestamp = 0;
        saveState();
        MatusLogger.log("Pomo", "Paused " + modeName + " session at " + timeString);
    }

    function stop() {
        active = false;
        finished = false;
        targetTimestamp = 0;
        reset();
        saveState();
        MatusLogger.log("Pomo", "Stopped and reset " + modeName + " session");
    }

    function reset() {
        active = false;
        finished = false;
        targetTimestamp = 0;
        remainingTime = duration;
        startTimestamp = Date.now();
        elapsedMs = 0;
        saveState();
    }

    function resetRotations() {
        rotations = 0;
        saveState();
        MatusLogger.log("Pomo", "Reset rotations counter");
    }

    function setMode(newMode) {
        if (mode === newMode && !finished)
            return;
        mode = newMode;
        active = false;
        finished = false;
        targetTimestamp = 0;
        reset();
    }

    function setFocusDuration(seconds) {
        focusTime = Math.max(60, seconds);
        if (mode === 0 && !active)
            reset();
        else
            saveState();
    }

    function setBreakDuration(seconds) {
        breakTime = Math.max(60, seconds);
        if (mode === 1 && !active)
            reset();
        else
            saveState();
    }

    function skip() {
        active = false;
        finished = false;
        targetTimestamp = 0;
        if (mode === 0) {
            mode = 1;
        } else {
            rotations++;
            mode = 0;
        }
        reset();
        MatusLogger.log("Pomo", "Skipped to " + modeName + " session");
    }

    function advanceAndStart() {
        if (!finished)
            return;
        finished = false;
        targetTimestamp = 0;
        if (mode === 0) {
            mode = 1;
        } else {
            rotations++;
            mode = 0;
        }
        reset();
        start();
    }

    function dismissFinished() {
        if (!finished)
            return;
        finished = false;
        targetTimestamp = 0;
        if (mode === 0) {
            mode = 1;
        } else {
            rotations++;
            mode = 0;
        }
        reset();
    }

    function completeSession() {
        active = false;
        targetTimestamp = 0;
        const wasFocus = mode === 0;

        MatusSoundService.play("complete");

        const title = wasFocus ? "Focus session completed!" : "Break finished!";
        const message = wasFocus ? ((rotations + 1) % 4 === 0 ? "Great job! Time for a longer break." : "Time for a short break.") : "Ready to focus again?";
        const actionLabel = wasFocus ? "Start break" : "Start focus";

        MatusNotificationService.sendNotificationActions("", title, message, true, "Pomodoro", [["start", actionLabel], ["view", "View"], ["dismiss", "Dismiss"]], key => {
            if (key === "start")
                root.advanceAndStart();
            else if (key === "view")
                MatusOverlays.toggleDashboard("clock", null);
            else if (key === "dismiss")
                root.dismissFinished();
        });

        if (autoContinue) {
            advanceAndStart();
        } else {
            finished = true;
            remainingTime = 0;
            saveState();
        }
    }

    onAutoContinueChanged: saveState()

    Component.onCompleted: {
        if (MatusState.stateLoaded)
            loadFromState();
    }

    Connections {
        function onStateLoadedChanged() {
            if (MatusState.stateLoaded)
                root.loadFromState();
        }

        target: MatusState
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
