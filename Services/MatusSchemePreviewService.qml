pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Live scheme-type swatches for the Theming settings page. Dry-runs matugen per
// scheme type against the current wallpaper (one run yields all modes) and
// caches results per (wallpaper, source index) in ~/.cache/matushell/scheme-previews/
Item {
    id: root

    // --- Public API ---

    readonly property var schemeTypes: ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"]
    property var previews: ({})

    // --- Local State ---

    readonly property string wallpaperKey: MatusWallpaperService.hashPath(MatusWallpaperService.resolvedPath())
    readonly property string cacheKey: root.wallpaperKey + "-" + MatusSourceColorService.activeIndex
    readonly property string cachePath: MatusWallpaperService.cacheDir + "/scheme-previews/" + root.cacheKey + ".json"
    property bool cacheSettled: false
    property bool ensurePending: false
    property bool dirty: false
    property var queue: []
    property string batchKey: ""

    // --- Public Functions ---

    // Indexes by currentTheme the actual resolved mode
    function swatchFor(schemeType) {
        var entry = root.previews[schemeType];
        if (!entry)
            return [];
        var m = Theming.currentTheme;
        var swatch = [entry.p[m], entry.c[m], entry.s[m]];
        return swatch[0] && swatch[1] && swatch[2] ? swatch : [];
    }

    // safe to call on every page open. Runs only when wallpaper
    // theming is active (custom generator bypasses matugen scheme types).
    function ensure() {
        root.ensurePending = true;
        root.startWhenSettled();
    }

    // --- Internal Functions ---

    function startWhenSettled() {
        if (!root.ensurePending || !root.cacheSettled || previewProc.running)
            return;
        root.ensurePending = false;
        if (!MatusConfig.wallpaperEnabled || MatusConfig.useCustomGenerator)
            return;
        root.batchKey = root.cacheKey;
        root.queue = root.missingTypes();
        root.runNext();
    }

    function missingTypes() {
        var missing = [];
        for (var i = 0; i < root.schemeTypes.length; i++) {
            var t = root.schemeTypes[i];
            if (!root.previews[t])
                missing.push(t);
        }
        return missing;
    }

    function runNext() {
        if (root.queue.length === 0) {
            if (root.dirty)
                root.writeCache();
            return;
        }
        previewProc.currentType = root.queue[0];
        previewProc.stderrText = "";
        previewProc.command = MatusWallpaperService.cachedMatugenCommand(MatusWallpaperService.resolvedPath(), "matugen --dry-run -t " + previewProc.currentType + " -m " + Theming.effectiveMode + " image " + MatusWallpaperService.shq(MatusWallpaperService.resolvedPath()) + " --source-color-index " + String(MatusSourceColorService.activeIndex) + " -j hex --old-json-output -q");
        previewProc.running = true;
    }

    // Merge one dry run's JSON into previews; failures keep the tile fallback.
    function applyRun(schemeType, stdoutText) {
        var parsed;
        try {
            parsed = JSON.parse(stdoutText);
        } catch (e) {
            MatusLogger.warn("Scheme", "malformed matugen output for " + schemeType);
            return;
        }
        var c = parsed.colors || {};
        if (!c.primary || !c.primary_container || !c.surface_container || !c.primary.dark || !c.primary.light || !c.primary_container.dark || !c.primary_container.light || !c.surface_container.dark || !c.surface_container.light) {
            MatusLogger.warn("Scheme", "incomplete colors for " + schemeType);
            return;
        }
        var next = Object.assign({}, root.previews);
        next[schemeType] = {
            "p": {
                "dark": c.primary.dark,
                "light": c.primary.light
            },
            "c": {
                "dark": c.primary_container.dark,
                "light": c.primary_container.light
            },
            "s": {
                "dark": c.surface_container.dark,
                "light": c.surface_container.light
            }
        };
        root.previews = next;
        root.dirty = true;
    }

    function writeCache() {
        root.dirty = false;
        previewFile.setText(JSON.stringify({
            "version": 1,
            "wallpaper": MatusWallpaperService.resolvedPath(),
            "schemes": root.previews
        }));
    }

    // Parse the cache file for the current wallpaper
    function loadCache(text) {
        if (text && text.length > 0) {
            try {
                var parsed = JSON.parse(text);
                var cached = parsed.version === 1 ? parsed.schemes : null;
                if (cached && typeof cached === "object") {
                    var next = {};
                    for (var k in cached)
                        next[k] = cached[k];
                    root.previews = next;
                }
            } catch (e) {
                MatusLogger.warn("Scheme", "malformed cache, regenerating");
            }
        }
        root.cacheSettled = true;
        root.startWhenSettled();
    }

    // Reset only — re-runs wait for the next page open (ensure()).
    onCacheKeyChanged: {
        root.previews = ({});
        root.dirty = false;
        root.cacheSettled = false;
    }

    // Per-wallpaper cache. Path swaps auto-reload (FileView default preload);
    // expected first-run misses are silenced, real failures logged.
    FileView {
        id: previewFile

        path: root.cachePath
        printErrors: false

        onLoaded: root.loadCache(previewFile.text())
        onLoadFailed: function (error) {
            if (error !== FileViewError.FileNotFound)
                MatusLogger.warn("Scheme", "cache read failed: " + FileViewError.toString(error));
            root.cacheSettled = true;
            root.startWhenSettled();
        }
        onSaveFailed: error => MatusLogger.warn("Scheme", "cache write failed: " + FileViewError.toString(error))
    }

    // Serialized dry-run chain — one decoded wallpaper in memory at a time.
    Process {
        id: previewProc

        property string currentType
        property string stderrText

        running: false

        stdout: StdioCollector {}

        stderr: StdioCollector {
            onStreamFinished: previewProc.stderrText = this.text.trim()
        }

        // stdout stream ends before process exit, so the collector is complete here.
        onExited: function (exitCode) {
            // Wallpaper/index changed mid-batch: previews were reset and the
            // recolor hook re-ensures, drop the stale result, don't touch the cache.
            var stale = root.cacheKey !== root.batchKey;
            if (stale) {
                root.queue = [];
            } else if (exitCode !== 0) {
                MatusLogger.warn("Scheme", "dry run failed for " + previewProc.currentType + ": " + previewProc.stderrText);
            } else {
                root.applyRun(previewProc.currentType, previewProc.stdout.text);
                root.queue.shift();
            }
            if (root.queue.length === 0) {
                if (root.dirty)
                    root.writeCache();
                // Drain/abort can leave a pending ensure (wallpaper switch or
                // page open mid-batch); callLater waits out the running flag.
                Qt.callLater(root.startWhenSettled);
                return;
            }
            root.runNext();
        }
    }
}
