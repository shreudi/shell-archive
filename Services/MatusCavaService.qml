pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Audio frequency visualizer data source.
// Spawns cava (https://github.com/karlstav/cava) via pipewire and exposes
// normalized bar data (0.0–1.0) to any consumer.
//
// Lifecycle: refcount-based. Call retain() in Component.onCompleted and
// release() in Component.onDestruction. cava only runs while refCount > 0
// — zero consumers → process stops, arrays clear.
//
// Config changes (bars, source) restart cava via a debounced timer since
// cava reads its config at startup. Crash recovery uses exponential backoff
// to prevent tight CPU loops when cava is missing or persistently failing.
Item {
    id: root

    // --- Public API ---

    // Normalized bar array matching MatusConfig.visualizerBars, values 0.0–1.0.
    property var cavaData: []

    // Lerp factor for additional client-side smoothing on top of cava's
    // built-in monstercat + gravity smoothing. Lower = gentler glide.
    readonly property real smoothFactor: 0.15

    // Amplitude gain applied after cava normalization (cava's autosens can leave
    // peaks well below 1.0). >1 = more reactive bars; values clamped to 1.0.
    readonly property real gain: 2.0

    // --- Internal State ---
    property int refCount: 0
    property int failCount: 0

    function retain() {
        root.refCount++;
        if (root.refCount === 1)
            startCava();
        MatusLogger.log("Cav", "retain → refCount=" + root.refCount);
    }

    function release() {
        if (root.refCount > 0)
            root.refCount--;
        if (root.refCount === 0) {
            crashBackoff.stop();
            cavaProc.running = false;
            root.cavaData = [];
            root.failCount = 0;
            MatusLogger.log("Cav", "release → stopped");
        }
    }

    function startCava() {
        root.failCount = 0;
        configRestartTimer.stop();
        cavaProc.running = true;
    }

    // Restart cava when bar count or source changes (debounced).
    // cava reads config at startup, so changing bars/source requires a restart.
    Timer {
        id: configRestartTimer

        interval: 200
        onTriggered: {
            if (root.refCount > 0 && cavaProc.running) {
                cavaProc.running = false;
                cavaProc.running = true;
            }
        }
    }

    Connections {
        function onVisualizerBarsChanged() {
            configRestartTimer.restart();
        }
        function onVisualizerSourceChanged() {
            configRestartTimer.restart();
        }
        function onVisualizerFpsChanged() {
            configRestartTimer.restart();
        }

        target: MatusConfig
    }

    // Crash recovery with backoff — prevents tight CPU loop if cava is
    // missing or persistently crashing. Quickshell has no onErrorOccurred
    // signal, so FailedToStart is caught via onRunningChanged instead.
    Timer {
        id: crashBackoff

        interval: 1000
        onTriggered: {
            if (root.refCount > 0)
                cavaProc.running = true;
        }
    }

    // ---

    Process {
        id: cavaProc

        running: false
        // Feed config to cava via stdin heredoc. Using pipewire input for
        // native integration with our Pipewire-based audio stack.
        // bar_delimiter = 59 → semicolon (ASCII 59) separates bar values.
        // ascii_max_range = 1000 → values 0–1000, normalized to 0.0–1.0 in onRead.
        command: ["sh", "-c", `
cava -p /dev/stdin <<'CAVAEOF'
[general]
bars = ${MatusConfig.visualizerBars}
framerate = ${MatusConfig.visualizerFps}
autosens = 1

[input]
method = pipewire
source = ${MatusConfig.visualizerSource === "auto" ? "auto" : MatusConfig.visualizerSource + ".monitor"}

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59

[smoothing]
monstercat = 1.5
waves = 0
gravity = 110
noise_reduction = 0.30
CAVAEOF
        `]

        stdout: SplitParser {
            onRead: data => {
                const newPoints = data.split(";").map(p => {
                    let v = parseFloat(p.trim()) / 1000 * root.gain;
                    return v > 1 ? 1 : v;
                }).filter(p => !isNaN(p));
                if (newPoints.length === 0)
                    return;

                // Interpolate toward new values for smoother animation, or
                // adopt as-is when bar count changes (e.g. user changes slider).
                let smoothed;
                if (root.cavaData.length !== newPoints.length) {
                    smoothed = newPoints;
                } else {
                    smoothed = [];
                    for (let i = 0; i < newPoints.length; i++)
                        smoothed.push(root.cavaData[i] + (newPoints[i] - root.cavaData[i]) * root.smoothFactor);
                }
                root.cavaData = smoothed;
            }
        }

        onStarted: {
            root.failCount = 0;
            MatusLogger.log("Cav", "cava started (bars=" + MatusConfig.visualizerBars + ")");
        }

        onExited: function (exitCode) {
            MatusLogger.warn("Cav", "cava exited (code=" + exitCode + ")");
        }

        onRunningChanged: {
            // Process died but we still want it running → backoff restart.
            // Catches both crashes and FailedToStart (which fires runningChanged
            // but not onExited). After 5 consecutive failures, give up.
            if (!running && root.refCount > 0) {
                root.failCount++;
                if (root.failCount >= 5) {
                    MatusLogger.error("Cav", "cava failed " + root.failCount + " times — giving up. Is cava installed?");
                    root.refCount = 0;
                    root.cavaData = [];
                    return;
                }
                const delay = Math.min(root.failCount * 1000, 5000);
                crashBackoff.interval = delay;
                crashBackoff.restart();
                MatusLogger.warn("Cav", "cava restart in " + delay + "ms (attempt " + root.failCount + ")");
            }
        }
    }
}
