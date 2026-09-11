pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core

// Singleton service managing screen recording lifecycle via gpu-screen-recorder.
// Handles process execution, elapsed timer, pause state, and status synchronization.
Item {
    id: root

    // --- Public API ---
    property bool isRecording: false
    property bool isPaused: false
    property int elapsedSeconds: 0
    readonly property string formattedElapsed: {
        const total = root.elapsedSeconds;
        const hrs = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = total % 60;
        const pad = function (n) {
            return n < 10 ? "0" + n : "" + n;
        };
        if (hrs > 0)
            return pad(hrs) + ":" + pad(mins) + ":" + pad(secs);
        return pad(mins) + ":" + pad(secs);
    }

    // --- Local State ---
    readonly property string recordScript: Qt.resolvedUrl("../scripts/internal/record.sh").toString().replace(/^file:\/\//, "")

    // --- Functions ---
    function startRegion(x, y, width, height, fps) {
        if (root.isRecording)
            return;

        // Hardware encoders require even dimensions
        const evenW = Math.max(2, Math.floor(width / 2) * 2);
        const evenH = Math.max(2, Math.floor(height / 2) * 2);
        const framerate = Math.min(60, fps || 60);
        const geom = evenW + "x" + evenH + "+" + x + "+" + y;

        MatusLogger.log("Rec", "Starting region recording: " + geom + " @" + framerate + "fps");
        Quickshell.execDetached([root.recordScript, "start", "--region", geom, "--framerate", "" + framerate]);
        Quickshell.execDetached(["notify-send", "-a", "ScreenRecorder", "-t", "4000", "Recording started", "Recording..."]);

        root.isRecording = true;
        root.isPaused = false;
        root.elapsedSeconds = 0;
        syncTimer.restart();
    }

    function startWindow(x, y, width, height, fps) {
        // Window recording on Wayland records static window bounds snapped to even integers
        root.startRegion(x, y, width, height, fps);
    }

    function startFullscreen(monitorName, fps) {
        if (root.isRecording)
            return;

        const framerate = Math.min(60, fps || 60);
        MatusLogger.log("Rec", "Starting fullscreen recording on " + (monitorName || "screen") + " @" + framerate + "fps");
        const args = [root.recordScript, "start", "--framerate", "" + framerate];
        if (monitorName && monitorName.length > 0) {
            args.push("--monitor");
            args.push(monitorName);
        }

        Quickshell.execDetached(args);
        Quickshell.execDetached(["notify-send", "-a", "ScreenRecorder", "-t", "4000", "Recording started", "Recording..."]);
        root.isRecording = true;
        root.isPaused = false;
        root.elapsedSeconds = 0;
        syncTimer.restart();
    }

    function startFullscreenNow() {
        if (root.isRecording) {
            root.stopRecording();
            return;
        }

        let monName = "";
        let refreshRate = 60;

        const focusedMon = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.monitor : null;
        if (focusedMon) {
            monName = focusedMon.name;
            if (focusedMon.lastIpcObject && focusedMon.lastIpcObject.refreshRate)
                refreshRate = Math.min(60, Math.round(focusedMon.lastIpcObject.refreshRate));
        } else if (Quickshell.screens.length > 0) {
            const first = Quickshell.screens[0];
            const m = Hyprland.monitorFor(first);
            if (m) {
                monName = m.name;
                if (m.lastIpcObject && m.lastIpcObject.refreshRate)
                    refreshRate = Math.min(60, Math.round(m.lastIpcObject.refreshRate));
            }
        }

        root.startFullscreen(monName, refreshRate);
    }

    function stopRecording() {
        if (!root.isRecording)
            return;

        MatusLogger.log("Rec", "Stopping recording");
        Quickshell.execDetached([root.recordScript, "stop"]);
        root.isRecording = false;
        root.isPaused = false;
        root.elapsedSeconds = 0;
        syncTimer.restart();
    }

    function togglePause() {
        if (!root.isRecording)
            return;

        MatusLogger.log("Rec", "Toggling recording pause");
        Quickshell.execDetached([root.recordScript, "pause"]);
        root.isPaused = !root.isPaused;
    }

    Component.onCompleted: {
        statusChecker.running = true;
    }

    // --- Elapsed Second Timer ---
    Timer {
        id: elapsedTimer

        interval: 1000
        repeat: true
        running: root.isRecording && !root.isPaused
        onTriggered: root.elapsedSeconds++
    }

    // --- Process State Sync ---
    // Checks if gpu-screen-recorder is alive in the background.
    Process {
        id: statusChecker

        command: ["pidof", "gpu-screen-recorder"]
        onExited: function (code) {
            const running = (code === 0);
            if (root.isRecording !== running) {
                root.isRecording = running;
                if (!running) {
                    root.isPaused = false;
                    root.elapsedSeconds = 0;
                }
            }
        }
    }

    Timer {
        id: syncTimer

        interval: 2500
        repeat: true
        running: true
        onTriggered: {
            if (!statusChecker.running)
                statusChecker.running = true;
        }
    }
}
