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
    // True between stopRecording() and the first status poll that reports the
    // recorder gone. gsr stays alive up to 10s after SIGINT while flushing the
    // mp4 — without this latch the poll would flip isRecording back on mid-flush.
    property bool stopPending: false

    // --- Functions ---
    // Capture options shared by every start mode, resolved from user config.
    // fps 0 = match the refresh rate of the given monitor (focused when empty);
    // bitrate 0 = use the quality preset instead of a custom CBR rate.
    function recordingArgs(monitorName) {
        const settings = MatusConfig.services.recording;
        const fps = settings.fps > 0 ? settings.fps : root.matchRefreshRate(monitorName);
        MatusLogger.log("Rec", "Capture settings: " + fps + "fps, quality=" + settings.quality + ", bitrate=" + (settings.bitrate > 0 ? settings.bitrate + "Mbps cbr" : "preset"));
        return ["--framerate", "" + fps, "--quality", settings.quality, "--bitrate", "" + settings.bitrate, "--tune", settings.tune];
    }

    // Refresh rate of the named monitor (or the focused one), rounded.
    function matchRefreshRate(monitorName) {
        let mon = Hyprland.focusedMonitor;
        if (monitorName && monitorName.length > 0) {
            for (const m of Hyprland.monitors.values) {
                if (m.name === monitorName) {
                    mon = m;
                    break;
                }
            }
        }
        return (mon && mon.lastIpcObject && mon.lastIpcObject.refreshRate) ? Math.round(mon.lastIpcObject.refreshRate) : 60;
    }

    // x/y/width/height are global logical (layout) coordinates, matching gsr's
    // slurp-compatible -region and the window path. The picked monitor drives
    // fps matching and logging; gsr itself resolves the monitor from the region.
    function startRegion(monitorName, x, y, width, height) {
        if (root.isRecording)
            return;

        // Hardware encoders require even dimensions
        const evenW = Math.max(2, Math.floor(width / 2) * 2);
        const evenH = Math.max(2, Math.floor(height / 2) * 2);
        const geom = evenW + "x" + evenH + "+" + Math.round(x) + "+" + Math.round(y);

        MatusLogger.log("Rec", "Starting region recording on " + (monitorName || "focused") + ": " + geom);
        Quickshell.execDetached([root.recordScript, "start", ...root.recordingArgs(monitorName), "--region", geom]);

        root.isRecording = true;
        root.isPaused = false;
        root.elapsedSeconds = 0;
        syncTimer.restart();
    }

    function startWindow(monitorName, x, y, width, height) {
        // Window recording on Wayland records static window bounds snapped to even integers
        root.startRegion(monitorName, x, y, width, height);
    }

    function startFullscreen(monitorName) {
        if (root.isRecording)
            return;

        MatusLogger.log("Rec", "Starting fullscreen recording on " + (monitorName || "screen"));
        const args = [root.recordScript, "start", ...root.recordingArgs(monitorName)];
        if (monitorName && monitorName.length > 0) {
            args.push("--monitor");
            args.push(monitorName);
        }

        Quickshell.execDetached(args);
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

        const focusedMon = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.monitor : null;
        if (focusedMon) {
            monName = focusedMon.name;
        } else if (Quickshell.screens.length > 0) {
            const m = Hyprland.monitorFor(Quickshell.screens[0]);
            if (m)
                monName = m.name;
        }

        root.startFullscreen(monName);
    }

    function stopRecording() {
        if (!root.isRecording)
            return;

        MatusLogger.log("Rec", "Stopping recording");
        root.stopPending = true;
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
    // Polls record.sh status: exit 0 + "recording"|"paused" while our recorder
    // is alive (pid-file scoped, so foreign gsr processes are ignored), exit 1
    // otherwise. Stdout arrives before onExited fires.
    Process {
        id: statusChecker

        property string statusText: ""

        command: [root.recordScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: statusChecker.statusText = this.text.trim()
        }
        onExited: function (code) {
            const out = statusChecker.statusText;
            statusChecker.statusText = "";
            // During a stop, ignore the flush window entirely: only a report of
            // "gone" may clear the latch and the UI state.
            if (root.stopPending) {
                if (code !== 0) {
                    root.stopPending = false;
                    root.isRecording = false;
                    root.isPaused = false;
                    root.elapsedSeconds = 0;
                }
                return;
            }
            if (code === 0) {
                root.isRecording = true;
                root.isPaused = (out === "paused");
            } else {
                root.isRecording = false;
                root.isPaused = false;
                root.elapsedSeconds = 0;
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
