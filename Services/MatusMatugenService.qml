pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Everything color generation: the internal palette write (matugen run emits
// the JSON dump on stdout, the service transforms + persists it — no matugen
// template), the live wallpaper color preview for the launcher carousel, and
// the two background dry-run batches (scheme-type previews and source-color
// candidates + trios), the batches with their per-wallpaper caches under
// ~/.cache/matushell/ (see docs). All image runs resolve to the 400px
// thumbnail when available — see cachedMatugenCommand for the policy.
//
// Trio roles differ by design: source tiles = [source, primaryContainer,
// surfaceContainer], scheme tiles = [primary, primaryContainer,
// surfaceContainer] — the source color is constant across scheme types, so
// scheme preview use primary instead
Item {
    id: root

    // --- Public API ---

    readonly property var schemeTypes: ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"]
    property var schemePreviews: ({})
    property var sourceColors: []

    // Chosen source index for the current wallpaper; 0 = matugen default.
    readonly property int sourceIndex: root.indexFor(root.wallpaperKey)

    property bool indexesSettled: false
    property bool sourceColorsSettled: false

    // --- Local State ---

    // Cache key: djb2 of the resolved wallpaper path.
    readonly property string wallpaperKey: MatusWallpaperService.hashPath(MatusWallpaperService.resolvedPath())
    readonly property string schemeCacheKey: root.wallpaperKey + "-" + root.sourceIndex
    readonly property string schemeCachePath: MatusWallpaperService.cacheDir + "/scheme-previews/" + root.schemeCacheKey + ".json"
    readonly property string sourceColorsCachePath: MatusWallpaperService.cacheDir + "/source-colors/" + root.wallpaperKey + ".json"

    // Trios are tied to the scheme type (invalidated on change).
    readonly property string trioKey: MatusConfig.wallpaper.matugenType

    // Internal palette file (Theming.qml watches it; custom generators get
    // the same path via $output). Nothing external should read this — nvim
    // consumes its own matugen template output instead (dots/matugen).
    readonly property string palettePath: MatusWallpaperService.cacheDir + "/colors.json"

    // Live color-preview contract for the launcher carousel: non-empty while
    // a foreign wallpaper is previewed, or while a live source-colour dry run
    // (previewSourceIndex) is active on the applied wallpaper. Every drift
    // source (path, mode, scheme type, per-wallpaper source index, gating)
    // funnels into this binding — a change re-runs the preview generation, an
    // empty key reverts to the applied palette.
    readonly property string previewKey: {
        if (!MatusConfig.wallpaper.enabled || MatusConfig.wallpaper.useCustomGenerator)
            return "";
        var resolved = MatusWallpaperService.resolvedPath();
        var wp = MatusWallpaperService.previewPath;
        var clean = wp.length > 0 ? MatusWallpaperService.cleanPath(wp) : "";
        if (clean.length === 0 || clean === resolved) {
            // Applied wallpaper on display — the palette comes from the applied
            // run; a live source-colour dry run (carousel ←/→) overrides it
            // while it points at a different index.
            if (root.previewSourceIndex < 0 || root.previewSourceIndex === root.sourceIndex)
                return "";
            return resolved + "|" + Theming.effectiveMode + "|" + MatusConfig.wallpaper.matugenType + "|" + root.previewSourceIndex;
        }
        return clean + "|" + Theming.effectiveMode + "|" + MatusConfig.wallpaper.matugenType + "|" + root.indexFor(MatusWallpaperService.hashPath(clean));
    }

    // Live source-colour dry-run override for the APPLIED wallpaper (launcher
    // carousel ←/→). -1 = none; never persisted. previewKey folds it in, so
    // setting it drives a preview generation and resetting reverts to the
    // applied palette. Cleared on any carousel move (previewPath change) or
    // applied-wallpaper change — it only survives while the carousel sits
    // still on the applied card.
    property int previewSourceIndex: -1

    // Key whose palette is currently live on Theming (skip redundant runs).
    property string previewDoneKey: ""

    // Set by applyWallpaper (holdPreview): keeps the preview palette on the
    // shell while the apply recolor runs, so the shell never flashes through
    // the OLD applied colors while waiting for the new palette (post-hooks
    // can stretch the run well past the handoff). Released when the new
    // applied palette lands, or by previewHoldTimer if it never does.
    property bool previewHold: false

    property bool schemeCacheSettled: false
    property bool schemeEnsurePending: false
    property bool sourceEnsurePending: false

    // True once matugen has run (startup or apply) so a mid-boot applyWallpaper
    // suppresses the redundant startup run.
    property bool startupRecolorDone: false

    property var indexes: ({})

    // index (as string) → {"c": {dark, light}, "s": {dark, light}}
    property var sourceTrios: ({})
    property string sourceTriosType: ""

    // --- Public Functions ---

    // Chosen source index for a wallpaper cache key; 0 = matugen default.
    function indexFor(key) {
        var idx = root.indexes[key];
        return typeof idx === "number" ? Math.max(0, Math.min(idx, 4)) : 0;
    }

    // Idempotent kick; safe to call on every page open / recolor success.
    function ensureSchemePreviews() {
        root.schemeEnsurePending = true;
        root.startSchemeBatch();
    }

    function ensureSourceColors() {
        root.sourceEnsurePending = true;
        root.startSourceBatch();
    }

    function schemeSwatchFor(schemeType) {
        var entry = root.schemePreviews[schemeType];
        if (!entry)
            return [];
        var m = Theming.currentTheme;
        var swatch = [entry.p[m], entry.c[m], entry.s[m]];
        return swatch[0] && swatch[1] && swatch[2] ? swatch : [];
    }

    function sourceSwatchFor(index) {
        var src = root.sourceColors[index];
        if (!src)
            return [];
        var trio = root.sourceTrios[String(index)];
        if (!trio || !trio.c || !trio.s)
            return [src];
        var m = Theming.currentTheme;
        return trio.c[m] && trio.s[m] ? [src, trio.c[m], trio.s[m]] : [src];
    }

    // Persists the override (deletes it for 0) and recolors through the normal
    // matugen path. No-op when the index is already active.
    function setSourceIndex(index) {
        if (index === root.sourceIndex)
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

    function recolor() {
        if (!MatusConfig.wallpaper.enabled)
            return;
        var p = MatusWallpaperService.resolvedPath();
        MatusLogger.log("Mat", "Recoloring mode " + Theming.effectiveMode + ": " + p);
        root.runRecolor(p);
    }

    // --- Internal Functions ---

    function startSchemeBatch() {
        if (!root.schemeEnsurePending || !root.schemeCacheSettled || schemeBatch.running)
            return;
        root.schemeEnsurePending = false;
        if (!MatusConfig.wallpaper.enabled || MatusConfig.wallpaper.useCustomGenerator)
            return;
        schemeBatch.start(root.missingSchemeTypes());
    }

    function startSourceBatch() {
        if (!root.sourceEnsurePending || !root.sourceColorsSettled || sourceBatch.running)
            return;
        root.sourceEnsurePending = false;
        if (!MatusConfig.wallpaper.enabled || MatusConfig.wallpaper.useCustomGenerator)
            return;
        sourceBatch.start(root.missingSourceRuns());
    }

    function missingSchemeTypes() {
        var missing = [];
        for (let i = 0; i < root.schemeTypes.length; i++) {
            const t = root.schemeTypes[i];
            if (!root.schemePreviews[t])
                missing.push(t);
        }
        return missing;
    }

    // "-1" fetches the colors list first; it expands into the per-index trio
    // runs once colors are known (see sourceBatch.onResult). matugen's
    // pickable range is 0-4.
    function missingSourceRuns() {
        if (root.sourceColors.length === 0)
            return ["-1"];
        var runs = [];
        var stale = root.sourceTriosType !== MatusConfig.wallpaper.matugenType;
        for (let i = 0; i < root.sourceColors.length; i++) {
            if (stale || !root.sourceTrios[String(i)])
                runs.push(String(i));
        }
        return runs;
    }

    // Shared matugen --dry-run invocation (one run yields all modes), through
    // the cache-clearing wrapper — see cachedMatugenCommand for why.
    function dryRunCommand(type, index) {
        var wp = MatusWallpaperService.resolvedPath();
        return cachedMatugenCommand(wp, "matugen --dry-run -t " + type + " -m " + Theming.effectiveMode + " image $image --source-color-index " + index + " -j hex --old-json-output -q");
    }

    // Merge one scheme dry run's JSON; failures keep the tile fallback.
    function applySchemeRun(schemeType, stdoutText) {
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
        var next = Object.assign({}, root.schemePreviews);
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
        root.schemePreviews = next;
        schemeBatch.dirty = true;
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
        var next = Object.assign({}, root.sourceTrios);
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
        root.sourceTrios = next;
        root.sourceTriosType = MatusConfig.wallpaper.matugenType;
        sourceBatch.dirty = true;
    }

    // Parse one --show-source-colors run (one hex per line). Failures leave
    // sourceColors empty (container stays in its empty state) — cap at 5.
    function applySourceColors(stdoutText) {
        var colors = [];
        var lines = stdoutText.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (/^#[0-9a-fA-F]{6}$/.test(line))
                colors.push(line);
        }
        if (colors.length === 0) {
            MatusLogger.warn("Src", "no source colors parsed");
            return;
        }
        root.sourceColors = colors.slice(0, 5);
        sourceBatch.dirty = true;
    }

    function writeSchemeCache() {
        schemeBatch.dirty = false;
        schemeCacheFile.setText(JSON.stringify({
            "version": 1,
            "wallpaper": MatusWallpaperService.resolvedPath(),
            "schemes": root.schemePreviews
        }));
    }

    function writeSourceColorsCache() {
        sourceBatch.dirty = false;
        sourceColorsCacheFile.setText(JSON.stringify({
            "version": 1,
            "wallpaper": MatusWallpaperService.resolvedPath(),
            "colors": root.sourceColors,
            "type": root.sourceTriosType,
            "trios": root.sourceTrios
        }));
    }

    // Parse the cache file for the current wallpaper; tolerate garbage and
    // older cache formats (versioned — mismatched versions regenerate).
    function loadSchemeCache(text) {
        if (text && text.length > 0) {
            try {
                const parsed = JSON.parse(text);
                const cached = parsed.version === 1 ? parsed.schemes : null;
                if (cached && typeof cached === "object") {
                    const next = {};
                    for (let k in cached)
                        next[k] = cached[k];
                    root.schemePreviews = next;
                }
            } catch (e) {
                MatusLogger.warn("Scheme", "malformed cache, regenerating");
            }
        }
        root.schemeCacheSettled = true;
        root.startSchemeBatch();
    }

    // Trios only load when their stored scheme type still matches.
    function loadSourceColorsCache(text) {
        if (text && text.length > 0) {
            try {
                const parsed = JSON.parse(text);
                if (parsed.version === 1) {
                    if (parsed.colors && parsed.colors.length > 0)
                        root.sourceColors = parsed.colors;
                    if (parsed.trios && typeof parsed.trios === "object" && parsed.type === MatusConfig.wallpaper.matugenType) {
                        const next = {};
                        for (let k in parsed.trios)
                            next[k] = parsed.trios[k];
                        root.sourceTrios = next;
                        root.sourceTriosType = parsed.type;
                    }
                }
            } catch (e) {
                MatusLogger.warn("Src", "malformed color cache, regenerating");
            }
        }
        root.sourceColorsSettled = true;
        root.startSourceBatch();
    }

    function loadIndexes(text) {
        if (text && text.length > 0) {
            try {
                const parsed = JSON.parse(text);
                if (parsed.version === 1 && parsed.indexes && typeof parsed.indexes === "object") {
                    const next = {};
                    for (let k in parsed.indexes)
                        next[k] = parsed.indexes[k];
                    root.indexes = next;
                }
            } catch (e) {
                MatusLogger.warn("Src", "malformed index map, resetting");
            }
        }
        root.indexesSettled = true;
        root.maybeStartupRecolor();
    }

    // Runs once after wallpaper is resolved at boot so colors always match the
    // displayed image. Waits on the source index overrides map — the startup
    // run must already apply a persisted override (re-kicked from loadIndexes).
    function maybeStartupRecolor() {
        if (root.startupRecolorDone || !MatusConfig.configLoaded || !MatusConfig.wallpaper.enabled || !root.indexesSettled)
            return;
        root.startupRecolorDone = true;
        var p = MatusWallpaperService.resolvedPath();
        MatusLogger.log("Mat", "startup: linking + coloring for \"" + p + "\"");
        MatusWallpaperService.updateCurrentLink(p);
        root.runRecolor(p);
    }

    // matugen is an idempotent CLI; the Process serializes overlapping calls
    // via onExited (last-wins). No debounce — it only adds fixed latency.
    // ponytail: a request arriving mid-run is only re-run if path/mode changed
    // — a scheme-type change rebinds `command` (ignored by a live process) and
    // is silently dropped, so source-color swatches can stay single-color
    // until the next recolor. Cover type in the onExited re-run check, or
    // better, queue requests when the Go service migration replaces this.
    function runRecolor(clean) {
        if (!MatusConfig.wallpaper.enabled)
            return;
        matugenProc.imagePath = clean;
        if (!matugenProc.running)
            matugenProc.running = true;
    }

    // Substitutes $wallpaper, $mode, $output into the user template; defaults
    // to matugen, which additionally prints the palette JSON dump on stdout
    // (parsed + persisted internally in onExited).
    function buildGeneratorCommand() {
        var custom = MatusConfig.wallpaper.useCustomGenerator;
        var gen = MatusConfig.wallpaper.generator;
        if (!custom || gen.length === 0)
            return cachedMatugenCommand(matugenProc.imagePath, "matugen image $image --source-color-index " + String(root.sourceIndex) + " -m " + Theming.effectiveMode + " -t " + MatusConfig.wallpaper.matugenType + " -j hex --old-json-output -q");
        var cmd = gen.replace(/\$wallpaper/g, MatusWallpaperService.shq(matugenProc.imagePath)).replace(/\$mode/g, Theming.effectiveMode).replace(/\$output/g, MatusWallpaperService.shq(root.palettePath));
        return ["sh", "-c", cmd];
    }

    // Wraps a matugen image invocation with the two shared image policies:
    // 1. Cache clearing — matugen's image cache (~/.cache/matugen/images,
    //    user config `caching = true`) keys on image path + scheme type but
    //    NOT the source color index, so a stale hit makes
    //    --source-color-index a silent no-op. Entries for BOTH path names
    //    (original + thumbnail) are cleared since the image arg is dynamic.
    // 2. Thumb resolution — $image in args becomes the 400px thumbnail when
    //    it exists, else the original path. matugen resizes every input to
    //    ≤128px internally (112px quantizer grid, 128px smart-scheme thumb),
    //    so the thumbnail yields the same palette while skipping the full
    //    res decode (~10x faster); routing EVERY run through one resolution
    //    is what keeps preview, swatches and apply producing identical
    //    palettes (caelestia derives its scheme from a 128px thumb too).
    // ponytail: always clearing forfeits matugen's image cache for repeated
    // runs of the same wallpaper; tracking the cached index per image would
    // avoid it if the latency ever matters (thumb runs are ~40ms).
    function cachedMatugenCommand(wp, args) {
        var thumb = MatusWallpaperService.thumbPath(wp);
        var shq = MatusWallpaperService.shq;
        var images = MatusWallpaperService.cacheBase + "/matugen/images/";
        var clear = "rm -f " + shq(images + baseName(wp) + ".") + "*.json " + shq(images + baseName(thumb) + ".") + "*.json";
        var pick = "\"$( [ -f " + shq(thumb) + " ] && printf %s " + shq(thumb) + " || printf %s " + shq(wp) + " )\"";
        return ["sh", "-c", clear + " && exec " + args.replace(/\$image/g, () => pick)];
    }

    function baseName(p) {
        return p.substring(p.lastIndexOf("/") + 1);
    }

    // Transforms one matugen JSON dump (colors.<role>.<mode>) into the
    // internal palette shape (colors.<mode>.<role> + resolved-mode current,
    // the dump's `default` entry). Returns null on malformed/incomplete
    // dumps — callers keep their previous state.
    function paletteFromDump(text) {
        var parsed;
        try {
            // A real run shares stdout with template/post-hook chatter (dry runs
            // are pure JSON) — keep only the JSON object between the braces.
            var start = text.indexOf("{");
            var end = text.lastIndexOf("}");
            if (start === -1 || end < start)
                return null;
            parsed = JSON.parse(text.substring(start, end + 1));
            if (!parsed || typeof parsed !== "object")
                return null;
        } catch (e) {
            MatusLogger.warn("Mat", "malformed color dump");
            return null;
        }
        var c = parsed.colors || {};
        if (!c.background || !c.background.default || !c.background.dark || !c.background.light) {
            MatusLogger.warn("Mat", "incomplete color dump");
            return null;
        }
        var out = {
            "current": c.background.default,
            "colors": {
                "dark": {},
                "light": {}
            }
        };
        for (var role in c) {
            if (!c[role] || !c[role].dark || !c[role].light)
                continue;
            out.colors.dark[role] = c[role].dark;
            out.colors.light[role] = c[role].light;
        }
        return out;
    }

    // Preview generation for the live previewKey target. Same thumb-resolved
    // image as every other run — the preview palette is exactly what applying
    // would produce: the previewed foreign wallpaper at its own source-index
    // override, or the applied wallpaper at the live source-colour override.
    function buildPreviewCommand() {
        var resolved = MatusWallpaperService.resolvedPath();
        var wp = MatusWallpaperService.cleanPath(MatusWallpaperService.previewPath);
        var onApplied = wp.length === 0 || wp === resolved;
        var path = onApplied ? resolved : wp;
        var idx = onApplied ? root.previewSourceIndex : root.indexFor(MatusWallpaperService.hashPath(wp));
        return cachedMatugenCommand(path, "matugen --dry-run -t " + MatusConfig.wallpaper.matugenType + " -m " + Theming.effectiveMode + " image $image --source-color-index " + idx + " -j hex --old-json-output -q");
    }

    // Keeps Theming's preview palette in sync with previewKey: empty key
    // reverts to the applied palette (deferred while previewHold is active),
    // the already-live key is skipped, and anything else (re)runs the
    // generation — a running process re-runs from onExited (last wins), so
    // carousel snaps never pile up.
    function updatePreviewRun() {
        if (root.previewKey === "") {
            if (root.previewHold)
                return;
            root.previewDoneKey = "";
            Theming.setPreviewPalette(null);
            return;
        }
        if (root.previewKey === root.previewDoneKey)
            return;
        if (!previewProc.running)
            previewProc.running = true;
    }

    // Apply-time palette continuity: called by applyWallpaper before it
    // clears previewPath. No-op when no preview palette is live.
    function holdPreview() {
        if (Theming.previewPalette === null)
            return;
        root.previewHold = true;
        previewHoldTimer.restart();
    }

    // Drops the hold; the preview palette reverts unless a fresh preview took
    // over (updatePreviewRun re-evaluates the current key).
    function releasePreviewHold() {
        if (!root.previewHold)
            return;
        root.previewHold = false;
        previewHoldTimer.stop();
        root.updatePreviewRun();
    }

    onPreviewKeyChanged: root.updatePreviewRun()

    // Wallpaper change: reset both domains. Source re-ensures itself; scheme
    // previews wait for the recolor the switch triggers.
    onWallpaperKeyChanged: {
        root.previewSourceIndex = -1;
        root.sourceColors = [];
        root.sourceTrios = ({});
        root.sourceTriosType = "";
        sourceBatch.dirty = false;
        root.sourceColorsSettled = false;
        root.ensureSourceColors();
    }

    onSchemeCacheKeyChanged: {
        root.schemePreviews = ({});
        schemeBatch.dirty = false;
        root.schemeCacheSettled = false;
    }

    // Scheme type change: trios are type-coupled — drop them; the recolor the
    // type change triggers re-ensures and regenerates in the background.
    onTrioKeyChanged: {
        root.sourceTrios = ({});
        root.sourceTriosType = "";
    }

    Component.onCompleted: root.maybeStartupRecolor()

    // Per-wallpaper caches. Path swaps auto-reload (FileView default preload);
    // expected first-run misses are silenced, real failures logged.
    FileView {
        id: schemeCacheFile

        path: root.schemeCachePath
        printErrors: false

        onLoaded: root.loadSchemeCache(schemeCacheFile.text())
        onLoadFailed: function (error) {
            if (error !== FileViewError.FileNotFound)
                MatusLogger.warn("Scheme", "cache read failed: " + FileViewError.toString(error));
            root.schemeCacheSettled = true;
            root.startSchemeBatch();
        }
        onSaveFailed: error => MatusLogger.warn("Scheme", "cache write failed: " + FileViewError.toString(error))
    }

    FileView {
        id: sourceColorsCacheFile

        path: root.sourceColorsCachePath
        printErrors: false

        onLoaded: root.loadSourceColorsCache(sourceColorsCacheFile.text())
        onLoadFailed: function (error) {
            if (error !== FileViewError.FileNotFound)
                MatusLogger.warn("Src", "cache read failed: " + FileViewError.toString(error));
            root.sourceColorsSettled = true;
            root.startSourceBatch();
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
            root.maybeStartupRecolor();
        }
        onSaveFailed: error => MatusLogger.warn("Src", "index map write failed: " + FileViewError.toString(error))
    }

    // Scheme-type preview batch — one item per scheme type.
    DryRunBatch {
        id: schemeBatch

        tag: "Scheme"
        liveKey: root.schemeCacheKey
        buildCommand: type => root.dryRunCommand(type, root.sourceIndex)
        onResult: (type, stdoutText) => root.applySchemeRun(type, stdoutText)
        onDrained: () => {
            if (schemeBatch.dirty)
                root.writeSchemeCache();
            // Drain/abort can leave a pending ensure (wallpaper switch or
            // page open mid-batch); callLater waits out the running flag.
            Qt.callLater(root.startSchemeBatch);
        }
    }

    // Source-color batch — "-1" fetches the candidates, then one trio run per
    // index (expansion in onResult).
    DryRunBatch {
        id: sourceBatch

        tag: "Src"
        liveKey: root.wallpaperKey + "|" + root.trioKey
        buildCommand: item => item === "-1" ? root.cachedMatugenCommand(MatusWallpaperService.resolvedPath(), "matugen image $image --show-source-colors -q") : root.dryRunCommand(MatusConfig.wallpaper.matugenType, item)
        onResult: (item, stdoutText) => {
            if (item === "-1") {
                root.applySourceColors(stdoutText);
                // Parse produced nothing (exit 0 but no valid hex lines):
                // drain instead of re-queueing "-1" — that would loop forever.
                sourceBatch.queue = root.sourceColors.length > 0 ? root.missingSourceRuns() : [];
            } else {
                root.applyTrioRun(item, stdoutText);
            }
        }
        onDrained: () => {
            if (sourceBatch.dirty)
                root.writeSourceColorsCache();
            // Drain can leave a pending ensure (wallpaper switch, type change
            // or page open mid-batch); callLater waits out the running flag.
            Qt.callLater(root.startSourceBatch);
        }
    }

    // Real recolor process — one run applies the user's external matugen
    // templates (hyprland, gtk, …) AND prints the palette JSON dump on
    // stdout, which the service transforms + persists itself (the internal
    // palette is no longer a matugen template). Captures stderr so failures
    // surface in the log.
    Process {
        id: matugenProc

        property string imagePath
        property string processedPath
        property string processedMode
        property string stderrText

        running: false
        command: root.buildGeneratorCommand()

        stdout: StdioCollector {}

        stderr: StdioCollector {
            onStreamFinished: matugenProc.stderrText = this.text.trim()
        }
        onRunningChanged: if (running) {
            processedPath = imagePath;
            processedMode = Theming.effectiveMode;
        }
        onExited: function (exitCode) {
            if (exitCode === 0) {
                if (MatusLogger.debug) {
                    // Matugen's real run stdout
                    var text = matugenProc.stdout.text;
                    var start = text.indexOf("{");
                    var end = text.lastIndexOf("}");
                    var chatter = (start !== -1 && end >= start ? text.substring(0, start) + text.substring(end + 1) : text).trim();
                    if (chatter.length > 0)
                        MatusLogger.log("Mat", chatter);
                }
                if (MatusConfig.wallpaper.useCustomGenerator) {
                    // Custom generators own their output — they write the
                    // palette file themselves via $output.
                    MatusLogger.log("Mat", "recolor done (custom generator): " + processedPath);
                } else {
                    var palette = root.paletteFromDump(matugenProc.stdout.text);
                    if (palette) {
                        paletteFile.setText(JSON.stringify(palette));
                        MatusLogger.log("Mat", "recolor done: " + processedPath);
                    } else {
                        MatusLogger.warn("Mat", "recolor produced no usable palette: " + processedPath);
                    }
                }
                // Warm scheme previews + source colors for this wallpaper in
                // the background so the Theming/Style pages always open with
                // live data ready.
                root.ensureSchemePreviews();
                root.ensureSourceColors();
            } else {
                const dp = MatusWallpaperService.defaultPath();
                if (processedPath !== dp) {
                    MatusLogger.warn("Mat", "recolor failed for \"" + processedPath + "\", falling back to default");
                    imagePath = dp;
                    running = true;
                    return;
                }
                MatusLogger.error("Mat", "recolor failed (exit " + exitCode + "): " + stderrText);
            }
            // Re-run if a newer path or mode change was queued while we were running.
            if (imagePath !== processedPath || Theming.effectiveMode !== processedMode)
                running = true;
        }
    }

    // Live preview palette generation (launcher carousel). Serializes via the
    // same last-wins pattern as matugenProc: the snapshot comparison in
    // onExited re-runs once with the fresh command when the key drifted
    // mid-run, and failed/malformed runs keep the previously shown palette.
    Process {
        id: previewProc

        property string processedKey
        property string stderrText

        running: false
        command: root.buildPreviewCommand()

        stdout: StdioCollector {}

        stderr: StdioCollector {
            onStreamFinished: previewProc.stderrText = this.text.trim()
        }
        onRunningChanged: if (running)
            previewProc.processedKey = root.previewKey
        onExited: function (exitCode) {
            if (root.previewKey === "")
                return;
            if (previewProc.processedKey !== root.previewKey) {
                previewProc.running = true;
                return;
            }
            if (exitCode !== 0) {
                MatusLogger.warn("Mat", "preview colors failed: " + previewProc.stderrText);
                return;
            }
            var palette = root.paletteFromDump(previewProc.stdout.text);
            if (palette) {
                Theming.setPreviewPalette(palette);
                root.previewDoneKey = root.previewKey;
            }
        }
    }

    // Internally-written palette file; Theming.qml watches it.
    FileView {
        id: paletteFile

        path: root.palettePath
        printErrors: false
        onSaveFailed: error => MatusLogger.warn("Mat", "palette write failed: " + FileViewError.toString(error))
    }

    // Carousel move / preview stop / apply: a source-index dry run only
    // survives while the carousel sits still on the applied wallpaper.
    Connections {
        function onPreviewPathChanged() {
            root.previewSourceIndex = -1;
        }

        target: MatusWallpaperService
    }

    // Reload-safe: if config finishes loading after the service is constructed.
    Connections {
        function onConfigLoadedChanged() {
            root.maybeStartupRecolor();
        }

        target: MatusConfig
    }

    // Theme toggle / settings mode change → recolor in the new mode. An
    // applied palette landing also releases a pending preview hold — that is
    // the moment the new colors are actually live and the held preview may
    // hand over without a flash.
    Connections {
        function onRecolorRequested() {
            root.recolor();
        }

        function onAppliedPaletteChanged() {
            root.releasePreviewHold();
        }

        target: Theming
    }

    // Failure backstop for the preview hold (recolor failed twice, palette
    // write failed, custom generator never wrote): show the real (old)
    // colors again rather than holding stale preview colors forever.
    Timer {
        id: previewHoldTimer

        interval: 5000
        onTriggered: root.releasePreviewHold()
    }

    // Shared dry-run batch runner — queue + staleness + drain on one reused
    // process. Items are opaque strings; the instance supplies the command
    // builder and result applier. Failed runs are dropped (retried on the
    // next ensure batch) — no retry loop inside a batch.
    component DryRunBatch: Process {
        id: batch

        // --- Public API ---
        property string tag: "Mat"

        // Batch runs abort when the live key stops matching the snapshot.
        property string liveKey
        property string batchKey
        property bool dirty: false
        property var queue: []
        property var buildCommand: item => []
        property var onResult: (item, stdoutText) => {}
        property var onDrained: () => {}

        // --- Internal State ---
        property string currentItem
        property string stderrText

        function start(runs) {
            batchKey = liveKey;
            dirty = false;
            queue = runs;
            batch.runNext();
        }

        function runNext() {
            if (batch.queue.length === 0) {
                batch.onDrained();
                return;
            }
            batch.currentItem = batch.queue[0];
            batch.stderrText = "";
            batch.command = batch.buildCommand(batch.currentItem);
            batch.running = true;
        }

        stdout: StdioCollector {}

        stderr: StdioCollector {
            onStreamFinished: batch.stderrText = this.text.trim()
        }

        // stdout stream ends before process exit, so the collector is complete
        // here. Key change mid-batch aborts the remaining queue (stale results
        // are dropped; the re-ensure regenerates against the new key).
        onExited: function (exitCode) {
            if (batch.liveKey !== batch.batchKey) {
                batch.queue = [];
            } else {
                const item = batch.queue.shift();
                if (exitCode !== 0)
                    MatusLogger.warn(batch.tag, "dry run failed (" + item + "): " + batch.stderrText);
                else
                    batch.onResult(item, batch.stdout.text);
            }
            batch.runNext();
        }
    }
}
