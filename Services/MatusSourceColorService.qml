pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Source-color picker backend for the Hub Style page. matugen 4.2's
// --show-source-colors prints the candidate source colors (one hex per line,
// most dominant first; pickable index range is 0-4) without generating a
// theme. Three concerns:
// 1. Candidate colors for the current wallpaper, cached per wallpaper in
//    ~/.cache/matushell/source-colors/ (same djb2-keying as scheme-previews).
// 2. Per-index preview trios ([source, primaryContainer, surfaceContainer])
//    for the picker tiles — one dry run per index at the user's current
//    scheme type, both modes stored and indexed at read time. Trios are
//    type-coupled: a matugenType change drops them and the recolor it
//    triggers re-ensures + regenerates in the background.
// 3. Per-wallpaper source index overrides, persisted as one map in
//    ~/.cache/matushell/source-indexes.json. Absent key = default 0, so
//    switching wallpapers falls back to 0 and switching back restores the
//    user's pick; selecting 0 deletes the override.
// Trio dry runs go through MatusWallpaperService.cachedMatugenCommand —
// matugen's image cache ignores the source index, so stale entries would
// silently serve the wrong palette.
// Not page-lazy: MatusWallpaperService.buildGeneratorCommand passes
// --source-color-index <activeIndex>, so this must instantiate with the
// wallpaper service and settle its map BEFORE the startup matugen run
// (MatusWallpaperService gates maybeStartupMatugen on indexesSettled).
// Deliberately NOT anchored in MatusStartService — the command-binding
// dependency instantiates it exactly when matugen theming is active.
Item {
    id: root

    // --- Public API ---

    // Hex source colors for the current wallpaper (max 5); [] while loading/missing.
    property var sourceColors: []

    // Chosen source index for the current wallpaper; 0 = matugen default.
    readonly property int activeIndex: {
        var idx = root.indexes[root.wallpaperKey];
        return typeof idx === "number" ? Math.max(0, Math.min(idx, 4)) : 0;
    }

    // True once the overrides map settled (loaded or absent) — gate for the
    // startup matugen run, which must already see persisted overrides.
    property bool indexesSettled: false

    // True once the current wallpaper's color cache settled (loaded or absent).
    property bool colorsSettled: false

    // --- Local State ---

    // Cache key: djb2 of the resolved wallpaper path (write-once images, same
    // precedent as wallthumbs / scheme-previews). ponytail: no pruning — one
    // ~2KB file (colors + trios) + one map entry per wallpaper ever themed;
    // rm -rf the dir to reclaim.
    readonly property string wallpaperKey: MatusWallpaperService.hashPath(MatusWallpaperService.resolvedPath())

    readonly property string colorsCachePath: MatusWallpaperService.cacheDir + "/source-colors/" + root.wallpaperKey + ".json"

    // Trios are generated for one scheme type; a type change drops them (the
    // resulting recolor re-ensures and regenerates).
    readonly property string trioKey: MatusConfig.matugenType

    property bool ensurePending: false

    // Snapshot the batch was built for ("key|type"); runs are dropped if the
    // current composite changes mid-batch (state was reset + the recolor hook
    // re-ensures).
    property string batchKey: ""

    property bool dirty: false

    property var indexes: ({})

    // index (as string) → {"c": {dark, light}, "s": {dark, light}}
    property var trios: ({})

    property string triosType: ""

    property var queue: []

    // --- Public Functions ---

    // [source, primaryContainer, surfaceContainer] hex triple for the given
    // source index at the current mode. [source] alone while the trio is
    // still generating; [] when the index is out of range.
    function swatchFor(index) {
        var src = root.sourceColors[index];
        if (!src)
            return [];
        var trio = root.trios[String(index)];
        if (!trio || !trio.c || !trio.s)
            return [src];
        var m = Theming.currentTheme;
        return trio.c[m] && trio.s[m] ? [src, trio.c[m], trio.s[m]] : [src];
    }

    // Persists the override (deletes it for 0) and recolors through the normal
    // matugen path. No-op when the index is already active.
    function setIndex(index) {
        if (index === root.activeIndex)
            return;
        var next = Object.assign({}, root.indexes);
        if (index <= 0)
            delete next[root.wallpaperKey];
        else
            next[root.wallpaperKey] = index;
        root.indexes = next;
        indexFile.setText(JSON.stringify({
            "version": 1,
            "indexes": next
        }));
        MatusLogger.log("Src", "Source color index " + index + " (key " + root.wallpaperKey + ")");
        Theming.recolorRequested();
    }

    // Idempotent kick; safe to call on every page open / recolor success.
    function ensure() {
        root.ensurePending = true;
        root.startWhenSettled();
    }

    // --- Internal Functions ---

    function startWhenSettled() {
        if (!root.ensurePending || !root.colorsSettled || colorsProc.running)
            return;
        root.ensurePending = false;
        if (!MatusConfig.wallpaperEnabled || MatusConfig.useCustomGenerator)
            return;
        root.batchKey = root.wallpaperKey + "|" + MatusConfig.matugenType;
        root.queue = root.missingRuns();
        root.runNext();
    }

    // "-1" fetches the colors list first; it expands into the per-index trio
    // runs once colors are known (see onExited).
    function missingRuns() {
        if (root.sourceColors.length === 0)
            return ["-1"];
        var runs = [];
        var stale = root.triosType !== MatusConfig.matugenType;
        for (var i = 0; i < root.sourceColors.length; i++) {
            if (stale || !root.trios[String(i)])
                runs.push(String(i));
        }
        return runs;
    }

    function runNext() {
        if (root.queue.length === 0) {
            if (root.dirty)
                root.writeCache();
            // Drain can leave a pending ensure (wallpaper switch, type change
            // or page open mid-batch); callLater waits out the running flag.
            Qt.callLater(root.startWhenSettled);
            return;
        }
        var current = root.queue[0];
        colorsProc.currentRun = current;
        colorsProc.stderrText = "";
        var wp = MatusWallpaperService.resolvedPath();
        if (current === "-1") {
            colorsProc.command = ["matugen", "image", wp, "--show-source-colors", "-q"];
        } else {
            colorsProc.command = MatusWallpaperService.cachedMatugenCommand(wp, "matugen --dry-run -t " + MatusConfig.matugenType + " -m " + Theming.effectiveMode + " image " + MatusWallpaperService.shq(wp) + " --source-color-index " + current + " -j hex --old-json-output -q");
        }
        colorsProc.running = true;
    }

    // Parse one --show-source-colors run (one hex per line). Failures leave
    // sourceColors empty (container stays in its empty state). matugen's
    // pickable range is 0-4 — cap at 5.
    function applyColors(stdoutText) {
        var colors = [];
        var lines = stdoutText.split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (/^#[0-9a-fA-F]{6}$/.test(line))
                colors.push(line);
        }
        if (colors.length === 0) {
            MatusLogger.warn("Src", "no source colors parsed");
            return;
        }
        root.sourceColors = colors.slice(0, 5);
        root.dirty = true;
    }

    // Merge one trio dry run's JSON; failures keep the source-only swatch.
    function applyTrioRun(index, stdoutText) {
        var parsed;
        try {
            parsed = JSON.parse(stdoutText);
        } catch (e) {
            MatusLogger.warn("Src", "malformed trio output for index " + index);
            return;
        }
        var c = parsed.colors || {};
        if (!c.primary_container || !c.surface_container || !c.primary_container.dark || !c.primary_container.light || !c.surface_container.dark || !c.surface_container.light) {
            MatusLogger.warn("Src", "incomplete trio colors for index " + index);
            return;
        }
        var next = Object.assign({}, root.trios);
        next[index] = {
            "c": {
                "dark": c.primary_container.dark,
                "light": c.primary_container.light
            },
            "s": {
                "dark": c.surface_container.dark,
                "light": c.surface_container.light
            }
        };
        root.trios = next;
        root.triosType = MatusConfig.matugenType;
        root.dirty = true;
    }

    function writeCache() {
        root.dirty = false;
        colorsFile.setText(JSON.stringify({
            "version": 2,
            "wallpaper": MatusWallpaperService.resolvedPath(),
            "colors": root.sourceColors,
            "type": root.triosType,
            "trios": root.trios
        }));
    }

    // Parse the cache file for the current wallpaper; tolerate garbage and
    // older cache formats (versioned — mismatched versions regenerate). Trios
    // only load when their stored scheme type still matches.
    function loadColorsCache(text) {
        if (text && text.length > 0) {
            try {
                var parsed = JSON.parse(text);
                if (parsed.version === 2) {
                    if (parsed.colors && parsed.colors.length > 0)
                        root.sourceColors = parsed.colors;
                    if (parsed.trios && typeof parsed.trios === "object" && parsed.type === MatusConfig.matugenType) {
                        var next = {};
                        for (var k in parsed.trios)
                            next[k] = parsed.trios[k];
                        root.trios = next;
                        root.triosType = parsed.type;
                    }
                }
            } catch (e) {
                MatusLogger.warn("Src", "malformed color cache, regenerating");
            }
        }
        root.colorsSettled = true;
        root.startWhenSettled();
    }

    function loadIndexes(text) {
        if (text && text.length > 0) {
            try {
                var parsed = JSON.parse(text);
                if (parsed.version === 1 && parsed.indexes && typeof parsed.indexes === "object") {
                    var next = {};
                    for (var k in parsed.indexes)
                        next[k] = parsed.indexes[k];
                    root.indexes = next;
                }
            } catch (e) {
                MatusLogger.warn("Src", "malformed index map, resetting");
            }
        }
        root.indexesSettled = true;
    }

    // Wallpaper change: reset everything; re-runs wait for the next ensure()
    // (recolor-success hook or page open re-kick).
    onWallpaperKeyChanged: {
        root.sourceColors = [];
        root.trios = ({});
        root.triosType = "";
        root.dirty = false;
        root.colorsSettled = false;
        root.ensure();
    }

    // Scheme type change: trios are type-coupled — drop them; the recolor the
    // type change triggers re-ensures and regenerates in the background.
    onTrioKeyChanged: {
        root.trios = ({});
        root.triosType = "";
    }

    // Per-wallpaper cache. Path swaps auto-reload (FileView default preload);
    // expected first-run misses are silenced, real failures logged.
    FileView {
        id: colorsFile

        path: root.colorsCachePath
        printErrors: false

        onLoaded: root.loadColorsCache(colorsFile.text())
        onLoadFailed: function (error) {
            if (error !== FileViewError.FileNotFound)
                MatusLogger.warn("Src", "cache read failed: " + FileViewError.toString(error));
            root.colorsSettled = true;
            root.startWhenSettled();
        }
        onSaveFailed: error => MatusLogger.warn("Src", "cache write failed: " + FileViewError.toString(error))
    }

    // Global overrides map — one tiny file, loaded once, rewritten on change.
    FileView {
        id: indexFile

        path: MatusWallpaperService.cacheDir + "/source-indexes.json"
        printErrors: false

        onLoaded: root.loadIndexes(indexFile.text())
        onLoadFailed: function (error) {
            if (error !== FileViewError.FileNotFound)
                MatusLogger.warn("Src", "index map read failed: " + FileViewError.toString(error));
            root.indexesSettled = true;
        }
        onSaveFailed: error => MatusLogger.warn("Src", "index map write failed: " + FileViewError.toString(error))
    }

    // One-shot run chain — the reused Process serializes overlapping runs via
    // onExited (last-wins), same pattern as the wallpaper matugen proc.
    Process {
        id: colorsProc

        property string currentRun
        property string stderrText

        running: false

        stdout: StdioCollector {}

        stderr: StdioCollector {
            onStreamFinished: colorsProc.stderrText = this.text.trim()
        }

        // stdout stream ends before process exit, so the collector is complete
        // here. Failed runs are dropped (retried on the next ensure batch) —
        // no retry loop inside a batch.
        onExited: function (exitCode) {
            var current = root.queue.shift();
            var stale = root.wallpaperKey + "|" + MatusConfig.matugenType !== root.batchKey;
            if (!stale) {
                if (exitCode !== 0) {
                    MatusLogger.warn("Src", "run failed (" + current + "): " + colorsProc.stderrText);
                } else if (current === "-1") {
                    root.applyColors(colorsProc.stdout.text);
                    root.queue = root.missingRuns();
                } else {
                    root.applyTrioRun(current, colorsProc.stdout.text);
                }
            }
            root.runNext();
        }
    }
}
