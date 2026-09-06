pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

Item {
    id: root

    // --- Public API ---

    // file:// URL, or "" when unset.
    readonly property string currentPath: MatusConfig.wallpaperPath

    // Active folder index in the picker (ephemeral, resets to 0 on restart).
    property int selectedDirectoryIndex: 0

    // Normalized user-added directories (file:// stripped for internal use).
    readonly property var directories: {
        var dirs = MatusConfig.wallpaperDirectories;
        if (!dirs || dirs.length === 0)
            return [];
        return dirs.map(function (d) {
            return d.indexOf("file://") === 0 ? d.substring(7) : d;
        });
    }

    // [{text, value}] for MatusSplitButton — last two path segments so deep paths stay readable.
    readonly property var directoryModel: {
        var dirs = root.directories;
        if (dirs.length === 0)
            return [];
        return dirs.map(function (d) {
            var parts = d.replace(/\/+$/, "").split("/");
            var label = parts.length >= 2 ? parts[parts.length - 2] + "/" + parts[parts.length - 1] : parts[parts.length - 1];
            return {
                "text": label,
                "value": d
            };
        });
    }

    // Selected user entry, else ~/Pictures/Wallpapers.
    readonly property string effectiveDirectory: {
        var dirs = root.directories;
        if (dirs.length > 0) {
            var idx = Math.max(0, Math.min(root.selectedDirectoryIndex, dirs.length - 1));
            var d = dirs[idx];
            return d.indexOf("file://") === 0 ? d : "file://" + d;
        }
        var pics = StandardPaths.standardLocations(StandardPaths.PicturesLocation);
        return (pics && pics.length > 0 ? pics[0] : "") + "/Wallpapers";
    }

    readonly property string cacheDir: cacheBase + "/matushell"
    readonly property string thumbDir: cacheDir + "/wallthumbs"

    // Resilience pointer so other tools can grab the last-used wallpaper without parsing config.
    readonly property string currentLinkPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation).toString().replace(/^file:\/\//, "") + "/Matushell/current"

    // --- Local State ---

    // Thumbnail cache (~/.cache/matushell/wallthumbs): keyed by djb2 hash of absolute
    // path (no content hash — wallpapers are write-once; rm -rf the dir to force regen).
    // First picker open misses and warms the cache, subsequent opens hit instantly.
    readonly property string cacheBase: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "")
    readonly property string thumbSize: "400"
    readonly property string thumbScript: Qt.resolvedUrl("../scripts/wallthumb.sh").toString().replace(/^file:\/\//, "")
    readonly property string quickshellColorsPath: cacheBase + "/matugen/quickshell.json"

    // True once matugen has run (startup or apply) so a mid-boot applyWallpaper
    // suppresses the redundant startup run.
    property bool startupMatugenDone: false

    // --- Public Functions ---

    // Dedupes by normalized path.
    function addDirectory(path) {
        var clean = cleanPath(path);
        if (!clean)
            return;
        var dirs = MatusConfig.wallpaperDirectories.slice();
        for (var i = 0; i < dirs.length; i++) {
            if (cleanPath(dirs[i]) === clean)
                return;
        }
        dirs.push(clean);
        MatusConfig.wallpaperDirectories = dirs;
        root.selectedDirectoryIndex = dirs.length - 1;
        MatusLogger.log("Wp", "Added wallpaper dir: " + clean);
    }

    // Clamps selectedDirectoryIndex.
    function removeDirectory(index) {
        var dirs = MatusConfig.wallpaperDirectories.slice();
        if (index < 0 || index >= dirs.length)
            return;
        dirs.splice(index, 1);
        MatusConfig.wallpaperDirectories = dirs;
        root.selectedDirectoryIndex = Math.max(0, Math.min(root.selectedDirectoryIndex, dirs.length - 1));
        MatusLogger.log("Wp", "Removed wallpaper dir at index " + index);
    }

    function selectDirectory(index) {
        var dirs = root.directories;
        root.selectedDirectoryIndex = Math.max(0, Math.min(index, dirs.length - 1));
    }

    // Persists path, refreshes the current-wallpaper symlink, and regenerates the
    // matugen scheme. matugen writes quickshell.json which Theming.qml watches —
    // closing the recolor loop without extra wiring.
    function applyWallpaper(path) {
        var clean = cleanPath(path);
        if (!clean || clean.length === 0) {
            MatusLogger.warn("Wp", "applyWallpaper called with empty path");
            return;
        }
        MatusConfig.wallpaperPath = "file://" + clean;
        startupMatugenDone = true; // an apply counts as the startup matugen
        Theming._overrideMode = ""; // clear session override so persisted preference applies
        updateCurrentLink(clean);
        MatusLogger.log("Wp", "Running color generator on \"" + clean + "\"");
        runMatugen(clean);
    }

    // Case-insensitive, protocol-agnostic.
    function isCurrentWallpaper(path) {
        var a = key(root.currentPath);
        var b = key(path);
        return a.length > 0 && a === b;
    }

    function thumbKey(path) {
        return hashPath(cleanPath(path));
    }

    function thumbPath(path) {
        return thumbDir + "/" + thumbKey(path) + ".jpg";
    }

    function thumbUrl(path) {
        return "file://" + thumbPath(path);
    }

    // Fire-and-forget. Atomic write inside the script means duplicate spawns are harmless.
    function ensureThumb(sourcePath) {
        var clean = cleanPath(sourcePath);
        if (!clean)
            return;
        Quickshell.execDetached([thumbScript, clean, thumbPath(sourcePath), thumbSize]);
    }

    // Writes the currentLinkPath symlink. sh -c chain guarantees mkdir before ln
    // (first-boot race); shq escapes single quotes so apostrophe-bearing paths
    // (e.g. "it's.jpg") don't break out.
    function updateCurrentLink(cleanPath) {
        if (!cleanPath)
            return;
        Quickshell.execDetached(["sh", "-c", "mkdir -p " + shq(currentLinkPath.substring(0, currentLinkPath.lastIndexOf('/'))) + " && ln -sf " + shq(cleanPath) + " " + shq(currentLinkPath)]);
    }

    function recolor() {
        if (!MatusConfig.wallpaperEnabled)
            return;
        var p = resolvedPath();
        MatusLogger.log("Wp", "Recoloring mode " + Theming.effectiveMode + ": " + p);
        runMatugen(p);
    }

    // --- Internal Functions ---

    // djb2 hash → unsigned base36. Pure JS, zero process spawns.
    function hashPath(s) {
        var h = 5381;
        for (var i = 0; i < s.length; i++)
            h = ((h << 5) + h + s.charCodeAt(i)) | 0;
        return (h >>> 0).toString(36);
    }

    function defaultPath() {
        return Qt.resolvedUrl("../assets/wallpaper/matushell.png").toString().replace(/^file:\/\//, "");
    }

    function resolvedPath() {
        var p = cleanPath(currentPath);
        if (p)
            return p;
        return defaultPath();
    }

    // Runs once after wallpaper is resolved at boot so colors always match the displayed image.
    // Waits on the source index overrides map — the startup run must already
    // apply a persisted override (re-kicked from its settled handler below).
    function maybeStartupMatugen() {
        if (startupMatugenDone || !MatusConfig.configLoaded || !MatusConfig.wallpaperEnabled || !MatusSourceColorService.indexesSettled)
            return;
        startupMatugenDone = true;
        var p = resolvedPath();
        MatusLogger.log("Wp", "startup: linking + coloring for \"" + p + "\"");
        updateCurrentLink(p);
        runMatugen(p);
    }

    // ponytail: matugen is an idempotent CLI; the Process serializes overlapping
    // calls via onExited (last-wins). No debounce — it only adds fixed latency.
    function runMatugen(clean) {
        if (!MatusConfig.wallpaperEnabled)
            return;
        matugenProc.imagePath = clean;
        if (!matugenProc.running)
            matugenProc.running = true;
    }

    // Substitutes $wallpaper, $mode, $output into the user template; defaults to matugen.
    function buildGeneratorCommand() {
        var custom = MatusConfig.useCustomGenerator;
        var gen = MatusConfig.wallpaperGenerator;
        if (!custom || gen.length === 0)
            return cachedMatugenCommand(matugenProc.imagePath, "matugen image " + shq(matugenProc.imagePath) + " --source-color-index " + String(MatusSourceColorService.activeIndex) + " -m " + Theming.effectiveMode + " -t " + MatusConfig.matugenType);
        var cmd = gen.replace(/\$wallpaper/g, shq(matugenProc.imagePath)).replace(/\$mode/g, Theming.effectiveMode).replace(/\$output/g, shq(quickshellColorsPath));
        return ["sh", "-c", cmd];
    }

    // Wraps a matugen invocation so the image's cache entries are removed
    // first. matugen's image cache (~/.cache/matugen/images, user config
    // `caching = true`) keys on image + scheme type only — the source color
    // index is NOT part of the key, so a cache hit skips generation and makes
    // --source-color-index a silent no-op. Clear + run in one shell (no race);
    // exec hands the PID over so exit codes propagate. args is a fully
    // quoted shell string starting with "matugen".
    // ponytail: always clearing forfeits matugen's cache for shell-driven runs
    // (~1s regen per recolor); tracking the cached index per image would
    // avoid it if the latency ever matters.
    function cachedMatugenCommand(wp, args) {
        var name = wp.substring(wp.lastIndexOf("/") + 1);
        return ["sh", "-c", "rm -f " + shq(cacheBase + "/matugen/images/" + name + ".") + "*.json && exec " + args];
    }

    // Strip file:// — preserve case for matugen + storage on case-sensitive FS.
    function cleanPath(p) {
        var s = asString(p);
        if (s.indexOf("file://") === 0)
            s = s.substring(7);
        return s;
    }

    function key(p) {
        return cleanPath(p).toLowerCase();
    }

    function asString(p) {
        if (typeof p === "string")
            return p;
        return p && p.toString ? p.toString() : "";
    }

    // POSIX single-quote escape: wraps s in '...' with embedded ' turned to '\''.
    function shq(s) {
        return "'" + s.replace(/'/g, "'\\''") + "'";
    }

    Component.onCompleted: maybeStartupMatugen()

    // Reload-safe: if config finishes loading after the service is constructed.
    Connections {
        function onConfigLoadedChanged() {
            maybeStartupMatugen();
        }

        target: MatusConfig
    }

    // Theme toggle / settings mode change → recolor in the new mode.
    Connections {
        function onRecolorRequested() {
            recolor();
        }

        target: Theming
    }

    // Source index overrides load async (cache file) — re-kick the startup
    // run once the map settles so a persisted override applies at boot.
    Connections {
        function onIndexesSettledChanged() {
            maybeStartupMatugen();
        }

        target: MatusSourceColorService
    }

    // matugen recolor process. Captures stderr so failures surface in the log.
    Process {
        id: matugenProc

        property string imagePath
        property string processedPath
        property string processedMode
        property string stderrText

        running: false
        command: root.buildGeneratorCommand()

        stdout: SplitParser {
            onRead: line => {
                if (MatusLogger.debug)
                    MatusLogger.log("Wp", (MatusConfig.useCustomGenerator && MatusConfig.wallpaperGenerator.length > 0 ? "custom: " : "matugen: ") + line.trim());
            }
        }

        stderr: StdioCollector {
            onStreamFinished: matugenProc.stderrText = this.text.trim()
        }
        onRunningChanged: if (running) {
            processedPath = imagePath;
            processedMode = Theming.effectiveMode;
        }
        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("Wp", "recolor done: " + processedPath);
                // Warm scheme previews + source colors for this wallpaper in
                // the background so the Theming/Style pages always open with
                // live data ready.
                MatusSchemePreviewService.ensure();
                MatusSourceColorService.ensure();
            } else {
                var dp = defaultPath();
                if (processedPath !== dp) {
                    MatusLogger.warn("Wp", "recolor failed for \"" + processedPath + "\", falling back to default");
                    imagePath = dp;
                    running = true;
                    return;
                }
                MatusLogger.error("Wp", "recolor failed (exit " + exitCode + "): " + stderrText);
            }
            // Re-run if a newer path or mode change was queued while we were running.
            if (imagePath !== processedPath || Theming.effectiveMode !== processedMode)
                running = true;
        }
    }
}
