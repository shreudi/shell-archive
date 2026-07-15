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
// release() in Component.onDestruction. cava only runs while _refCount > 0
// — zero consumers → process stops, arrays clear.
Singleton {
    id: root

    // Normalized bar array matching MatusConfig.visualizerBars, values 0.0–1.0.
    property var cavaData: []

    // Lerp factor for additional client-side smoothing on top of cava's
    // built-in monstercat + gravity smoothing. Lower = gentler glide.
    readonly property real smoothFactor: 0.15

    property int _refCount: 0

    // ---

    function retain() {
        root._refCount++;
        MatusLogger.log("Cav", "retain → refCount=" + root._refCount);
    }

    function release() {
        if (root._refCount > 0)
            root._refCount--;
        if (root._refCount === 0) {
            root.cavaData = [];
            MatusLogger.log("Cav", "release → stopped");
        }
    }

    // ---

    Process {
        id: cavaProc

        running: root._refCount > 0
        // Feed config to cava via stdin heredoc. Using pipewire input for
        // native integration with our Pipewire-based audio stack.
        // bar_delimiter = 59 → semicolon (ASCII 59) separates bar values.
        // ascii_max_range = 1000 → values 0–1000, normalized to 0.0–1.0 in onRead.
        command: ["sh", "-c", `
cava -p /dev/stdin <<'CAVAEOF'
[general]
bars = ${MatusConfig.visualizerBars}
framerate = 60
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
                const newPoints = data.split(";").map(p => parseFloat(p.trim()) / 1000).filter(p => !isNaN(p));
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

        onStarted: MatusLogger.log("Cav", "cava started (bars=" + MatusConfig.visualizerBars + ")")
        onExited: function (exitCode, exitStatus) {
            MatusLogger.warn("Cav", "cava exited (code=" + exitCode + ")");
        }
    }
}
