pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Live scheme-type swatches for the Theming settings page. Dry-runs matugen per
// scheme type against the current wallpaper (one run yields all modes) and
// caches results per (wallpaper, source index) in ~/.cache/matushell/scheme-previews/
// — re-keyed on source index overrides so swatches always match the applied theme.
// Page-lazy by design — only referenced by ThemeSettings, so it instantiates on
// first page open; deliberately NOT anchored in MatusStartService.
Item {
    id: root

    // --- Public API ---

    // All matugen scheme types dry-run for the current wallpaper.
    readonly property var schemeTypes: ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"]

    // scheme type → {"p"|"c"|"s": {"dark": hex, "light": hex}}
    // (primary / primaryContainer / surfaceContainer — visually distinct trio)
    property var previews: ({})

    // --- Local State ---

    // Cache key: djb2 of the resolved wallpaper path (write-once images, same
    // precedent as wallthumbs). ponytail: no pruning — one ~1KB file per
    // wallpaper ever themed; rm -rf the dir to reclaim.
    readonly property string wallpaperKey: MatusWallpaperService.hashPath(MatusWallpaperService.resolvedPath())

    // Preview batches are indexed by wallpaper AND active source color index —
    // an override re-keys the cache so swatches track the applied theme.
    readonly property string cacheKey: root.wallpaperKey + "-" + MatusSourceColorService.activeIndex

    readonly property string cachePath: MatusWallpaperService.cacheDir + "/scheme-previews/" + root.cacheKey + ".json"

    // True once the cache file for the current wallpaper settled (loaded or absent).
    property bool cacheSettled: false

    property bool ensurePending: false

    property bool dirty: false

    property var queue: []

    // Wallpaper/index the current queue was built for; runs are dropped if the
    // cache key changes mid-batch (previews reset + recolor re-ensures).
    property string batchKey: ""

    // --- Public Functions ---

    // [primary, secondary, tertiary] for the active mode; [] while unknown
    // (tiles fall back to their hardcoded swatches). Indexes by currentTheme —
    // the resolved mode — since effectiveMode is the raw preference and can
    // literally be "smart".
    function swatchFor(schemeType) {
        var entry = root.previews[schemeType];
        if (!entry)
            return [];
        var m = Theming.currentTheme;
        var swatch = [entry.p[m], entry.c[m], entry.s[m]];
        return swatch[0] && swatch[1] && swatch[2] ? swatch : [];
    }

    // Idempotent kick; safe to call on every page open. Runs only when wallpaper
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
        // --old-json-output dumps dark+light in one run; -m only steers the real
        // pipeline — previews store both modes and index at read time. The
        // source index tracks MatusSourceColorService so previews match the
        // theme the real run generates. Runs go through cachedMatugenCommand —
        // matugen's image cache ignores the source index, so a stale entry
        // would silently serve the wrong palette.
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

    // Parse the cache file for the current wallpaper; tolerate garbage and
    // older cache formats (versioned — mismatched versions regenerate).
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
            // recolor hook re-ensures — drop the stale result, don't touch the cache.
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
