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
// Performance optimizations:
// 1. Zero-allocation in-place character parser (parseInto) into a scratch array.
// 2. Change suppression: framesEqual skips property updates if cava output is unchanged.
// 3. Native silence detection with hysteresis, avoiding Math.max.apply across consumers.
Item {
    id: root

    // --- Public API ---

    // Normalized bar array matching MatusConfig.visualizerBars, values 0.0–1.0.
    property var cavaData: []

    // True when audio levels across all bars are below the silence threshold (<0.02).
    property bool isSilent: true

    // True when audio is actively playing (holds true for 5s after audio stops).
    property bool active: false

    // Service-level enable toggle. Set false by CavaIpc to fully shut down CAVA.
    property bool enabled: true

    // Lerp factor for additional client-side smoothing on top of cava's
    // built-in monstercat + gravity smoothing. Lower = gentler glide.
    readonly property real smoothFactor: 0.10

    // Amplitude gain applied after cava normalization (cava's autosens can leave
    // peaks well below 1.0). >1 = more reactive bars; values clamped to 1.0.
    readonly property real gain: MatusConfig.visualizerGain

    // Effective bar count sent to CAVA (clamped >= 2 and guaranteed even for stereo mode).
    readonly property int effectiveBars: {
        const raw = Math.max(2, Math.round(MatusConfig.visualizerBars));
        return raw % 2 === 0 ? raw : raw + 1;
    }

    // --- Internal State ---
    property int refCount: 0
    property int failCount: 0
    property int silenceCounter: 0
    property bool isRestarting: false

    readonly property string configDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/matushell"

    // Reused scratch buffer for parsing raw ASCII integers (0..1000)
    property var scratch: []

    function configText() {
        return ["[general]", "bars = " + root.effectiveBars, "framerate = " + MatusConfig.visualizerFps, "autosens = 1", "", "[input]", "method = pipewire", "source = " + (MatusConfig.visualizerSource === "auto" ? "auto" : MatusConfig.visualizerSource + ".monitor"), "", "[output]", "method = raw", "raw_target = /dev/stdout", "data_format = ascii", "ascii_max_range = 1000", "bar_delimiter = 59", "", "[smoothing]", "monstercat = 1.5", "waves = 0", "gravity = 110", "noise_reduction = 0.30", ""].join("\n");
    }

    function framesEqual(a, b) {
        if (a.length !== b.length)
            return false;
        for (let i = 0; i < a.length; i++) {
            if (Math.abs(a[i] - b[i]) > 0.002)
                return false;
        }
        return true;
    }

    // Zero-allocation parser: reads semicolon-delimited ASCII numbers into out array.
    function parseInto(line, out) {
        let count = 0;
        let acc = 0;
        let has = false;
        const len = line.length;
        for (let i = 0; i < len; i++) {
            const c = line.charCodeAt(i);
            if (c >= 48 && c <= 57) {
                // '0'..'9'
                acc = acc * 10 + (c - 48);
                has = true;
            } else if (c === 59) {
                // ';'
                if (has) {
                    out[count++] = acc;
                    acc = 0;
                    has = false;
                }
            }
        }
        if (has)
            out[count++] = acc;
        return count;
    }

    function onFrame(line) {
        root.failCount = 0;
        const s = root.scratch;
        const total = root.parseInto(line, s);
        if (total === 0)
            return;

        const next = new Array(total);
        let maxVal = 0;
        const prev = root.cavaData;
        const hasPrev = prev.length === total;
        const factor = root.smoothFactor;
        const g = root.gain;

        for (let i = 0; i < total; i++) {
            const raw = s[i];
            let v = raw / 1000;
            if (v > 1.0)
                v = 1.0;
            else if (v < 0.0)
                v = 0.0;

            const val = hasPrev ? prev[i] + (v - prev[i]) * factor : v;
            next[i] = val;
            if (val > maxVal)
                maxVal = val;
        }

        // Silence detection with 10-frame hysteresis before marking silent
        if (maxVal < 0.02) {
            if (root.silenceCounter < 30)
                root.silenceCounter++;
            if (root.silenceCounter >= 10 && !root.isSilent)
                root.isSilent = true;
        } else {
            root.silenceCounter = 0;
            if (root.isSilent)
                root.isSilent = false;
        }

        // Suppress redundant property notifications when frame hasn't changed
        if (!root.framesEqual(root.cavaData, next))
            root.cavaData = next;
    }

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
            configRestartTimer.stop();
            crashBackoff.stop();
            silenceHoldTimer.stop();
            cavaProc.running = false;
            root.cavaData = [];
            root.isSilent = true;
            root.active = false;
            root.failCount = 0;
            MatusLogger.log("Cav", "release → stopped");
        }
    }

    function startCava() {
        restartCava();
    }

    function restartCava() {
        if (!root.enabled || root.refCount <= 0)
            return;
        crashBackoff.stop();
        configRestartTimer.stop();
        root.failCount = 0;
        configFile.setText(root.configText());
        configFile.waitForJob();
        if (cavaProc.running) {
            root.isRestarting = true;
            cavaProc.running = false;
        }
        cavaProc.running = true;
    }

    onEnabledChanged: {
        if (!enabled) {
            configRestartTimer.stop();
            crashBackoff.stop();
            silenceHoldTimer.stop();
            cavaProc.running = false;
            root.cavaData = [];
            root.isSilent = true;
            root.active = false;
            MatusLogger.log("Cav", "disabled via enabled=false");
        } else if (root.refCount > 0) {
            startCava();
        }
    }

    onIsSilentChanged: {
        if (!isSilent) {
            silenceHoldTimer.stop();
            root.active = true;
        } else {
            silenceHoldTimer.restart();
        }
    }

    // Inactivity hold timer: keeps active true for 5s of silence before marking inactive.
    Timer {
        id: silenceHoldTimer

        interval: 5000
        repeat: false
        onTriggered: root.active = false
    }

    // Restart cava when bar count or source changes (debounced).
    Timer {
        id: configRestartTimer

        interval: 200
        onTriggered: root.restartCava()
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

    // Crash recovery with backoff
    Timer {
        id: crashBackoff

        interval: 1000
        onTriggered: {
            if (root.enabled && root.refCount > 0)
                cavaProc.running = true;
        }
    }

    FileView {
        id: configFile

        path: root.configDir + "/cava.conf"
        printErrors: true
    }

    Process {
        id: cavaProc

        running: false
        command: ["cava", "-p", configFile.path]

        stdout: SplitParser {
            onRead: data => root.onFrame(data)
        }

        stderr: SplitParser {
            onRead: data => {
                const msg = data.trim();
                if (msg.length > 0)
                    MatusLogger.warn("Cav", msg);
            }
        }

        onStarted: {
            MatusLogger.log("Cav", "cava started (bars=" + root.effectiveBars + ")");
        }

        onExited: function (exitCode) {
            if (root.isRestarting || !root.enabled || root.refCount === 0)
                return;
            MatusLogger.warn("Cav", "cava exited (code=" + exitCode + ")");
        }

        onRunningChanged: {
            if (root.isRestarting) {
                if (!running)
                    root.isRestarting = false;
                return;
            }
            // Only treat exit as a crash when the service actually wants cava running —
            // an IPC disable stops the process on purpose (refCount may still be > 0).
            if (!running && root.enabled && root.refCount > 0) {
                root.failCount++;
                if (root.failCount >= 5) {
                    MatusLogger.error("Cav", "cava failed " + root.failCount + " times — giving up. Is cava installed?");
                    root.refCount = 0;
                    root.cavaData = [];
                    root.isSilent = true;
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
