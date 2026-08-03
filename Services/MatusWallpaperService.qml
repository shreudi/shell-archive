pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

Item {
    id: root

    // Current persisted wallpaper (file:// URL, or "" when unset).
    readonly property string currentPath: MatusConfig.wallpaperPath

    // Which folder is active in the picker (ephemeral, resets to 0 on restart).
    property int selectedDirectoryIndex: 0

    // Normalized list of user-added directories (strips file:// for internal use).
    readonly property var directories: {
        var dirs = MatusConfig.wallpaperDirectories;
        if (!dirs || dirs.length === 0)
            return [];
        return dirs.map(function (d) {
            return d.indexOf("file://") === 0 ? d.substring(7) : d;
        });
    }

    // [{text: displayName, value: fullPath}] — drives MatusSplitButton model.
    readonly property var directoryModel: {
        var dirs = root.directories;
        if (dirs.length === 0)
            return [];
        return dirs.map(function (d) {
            // Display the last two path segments so deep paths stay readable.
            var parts = d.replace(/\/+$/, "").split("/");
            var label = parts.length >= 2 ? parts[parts.length - 2] + "/" + parts[parts.length - 1] : parts[parts.length - 1];
            return {
                "text": label,
                "value": d
            };
        });
    }

    // Resolved scan directory: selected user entry, else ~/Pictures/Wallpapers.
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

    // --- Thumbnail cache (~/.cache/matushell/wallthumbs) ---
    // Keyed by a djb2 hash of the absolute path (no file-content hash — wallpapers
    // are write-once in practice; rm -rf the dir to force regeneration). Matches
    // caelestia's on-demand strategy: first picker open misses and warms the cache,
    // subsequent opens hit instantly.
    readonly property string _cacheBase: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "")
    readonly property string cacheDir: _cacheBase + "/matushell"
    readonly property string thumbDir: cacheDir + "/wallthumbs"
    readonly property string _thumbSize: "400"
    readonly property string _thumbScript: Qt.resolvedUrl("../scripts/wallthumb.sh").toString().replace(/^file:\/\//, "")
    readonly property string _quickshellColorsPath: _cacheBase + "/matugen/quickshell.json"

    // --- Startup matugen guard ---
    // True once matugen has run (startup or apply) so a mid-boot applyWallpaper
    // suppresses the redundant startup run.
    property bool _startupMatugenDone: false

    // Add a folder path to the list (dedupes by normalized path).
    function addDirectory(path) {
        var clean = _cleanPath(path);
        if (!clean)
            return;
        var dirs = MatusConfig.wallpaperDirectories.slice();
        for (var i = 0; i < dirs.length; i++) {
            if (_cleanPath(dirs[i]) === clean)
                return; // already in list
        }
        dirs.push(clean);
        MatusConfig.wallpaperDirectories = dirs;
        root.selectedDirectoryIndex = dirs.length - 1;
        MatusLogger.log("Wp", "Added wallpaper dir: " + clean);
    }

    // Remove the folder at the given index; clamps selectedDirectoryIndex.
    function removeDirectory(index) {
        var dirs = MatusConfig.wallpaperDirectories.slice();
        if (index < 0 || index >= dirs.length)
            return;
        dirs.splice(index, 1);
        MatusConfig.wallpaperDirectories = dirs;
        root.selectedDirectoryIndex = Math.max(0, Math.min(root.selectedDirectoryIndex, dirs.length - 1));
        MatusLogger.log("Wp", "Removed wallpaper dir at index " + index);
    }

    // Switch the active directory shown in the picker grid.
    function selectDirectory(index) {
        var dirs = root.directories;
        root.selectedDirectoryIndex = Math.max(0, Math.min(index, dirs.length - 1));
    }

    // Apply a wallpaper: persist its path, refresh the current-wallpaper symlink,
    // and regenerate the matugen color scheme. matugen reads ~/.config/matugen/config.toml
    // and writes the quickshell.json cache that Theming.qml watches — closing the
    // recolor loop without extra wiring.
    function applyWallpaper(path) {
        var clean = _cleanPath(path);
        if (!clean || clean.length === 0) {
            MatusLogger.warn("Wp", "applyWallpaper called with empty path");
            return;
        }
        MatusConfig.wallpaperPath = "file://" + clean;
        _startupMatugenDone = true; // an apply counts as the startup matugen
        Theming._overrideMode = ""; // clear session override so persisted preference applies
        updateCurrentLink(clean);
        MatusLogger.log("Wp", "Running color generator on \"" + clean + "\"");
        _runMatugen(clean);
    }

    // True if path matches the current wallpaper (case-insensitive, protocol-agnostic).
    function isCurrentWallpaper(path) {
        var a = _key(root.currentPath);
        var b = _key(path);
        return a.length > 0 && a === b;
    }

    // --- Thumbnail helpers ---
    // djb2 hash → unsigned base36. Pure JS, zero process spawns, short deterministic name.
    function _hashPath(s) {
        var h = 5381;
        for (var i = 0; i < s.length; i++)
            h = ((h << 5) + h + s.charCodeAt(i)) | 0;
        return (h >>> 0).toString(36);
    }

    function thumbKey(path) {
        return _hashPath(_cleanPath(path));
    }

    function thumbPath(path) {
        return thumbDir + "/" + thumbKey(path) + ".jpg";
    }

    function thumbUrl(path) {
        return "file://" + thumbPath(path);
    }

    // Fire-and-forget thumbnail generation. Atomic write inside the script means
    // duplicate spawns for the same file are harmless (last writer wins).
    function ensureThumb(sourcePath) {
        var clean = _cleanPath(sourcePath);
        if (!clean)
            return;
        Quickshell.execDetached([_thumbScript, clean, thumbPath(sourcePath), _thumbSize]);
    }

    // --- Current wallpaper symlink (~/.cache/matushell/current) ---
    // Cheap resilience pointer: other tools / future features can grab the last-used
    // wallpaper without parsing config. mkdir is idempotent; ln -sf overwrites.
    function updateCurrentLink(cleanPath) {
        if (!cleanPath)
            return;
        // sh -c chain guarantees mkdir completes before ln (first-boot race).
        // _shq escapes single quotes so apostrophe-bearing paths (e.g. "it's.jpg")
        // don't break out of the quoting.
        Quickshell.execDetached(["sh", "-c", "mkdir -p " + _shq(cacheDir) + " && ln -sf " + _shq(cleanPath) + " " + _shq(cacheDir + "/current")]);
    }

    // --- Startup matugen ---
    // Runs once after the wallpaper is fully resolved at boot (user path, or the
    // bundled default on first boot) so colors always match the displayed image.
    function _defaultPath() {
        return Qt.resolvedUrl("../assets/wallpaper/matushell.png").toString().replace(/^file:\/\//, "");
    }

    function _resolvedPath() {
        var p = _cleanPath(currentPath);
        if (p)
            return p;
        return _defaultPath();
    }

    function _maybeStartupMatugen() {
        if (_startupMatugenDone || !MatusConfig.configLoaded || !MatusConfig.wallpaperEnabled)
            return;
        _startupMatugenDone = true;
        var p = _resolvedPath();
        MatusLogger.log("Wp", "startup: linking + coloring for \"" + p + "\"");
        updateCurrentLink(p);
        _runMatugen(p);
    }

    // ponytail: matugen is an idempotent CLI; the Process serializes overlapping
    // calls via onExited (last-wins). No debounce — it only adds fixed latency.
    function _runMatugen(clean) {
        if (!MatusConfig.wallpaperEnabled)
            return;
        matugenProc._imagePath = clean;
        if (!matugenProc.running)
            matugenProc.running = true;
    }

    // Re-run matugen on the current wallpaper in the new colorScheme mode.
    // Triggered by theme toggle / settings mode change via Theming.recolorRequested.
    function recolor() {
        if (!MatusConfig.wallpaperEnabled)
            return;
        var p = _resolvedPath();
        MatusLogger.log("Wp", "Recoloring mode " + Theming.effectiveMode + ": " + p);
        _runMatugen(p);
    }

    // Build the command dynamically. If useCustomGenerator is false or wallpaperGenerator
    // is empty, use matugen default; else substitute $wallpaper, $mode, and $output
    // placeholders into the user's template and run via sh -c.
    function _buildGeneratorCommand() {
        var custom = MatusConfig.useCustomGenerator;
        var gen = MatusConfig.wallpaperGenerator;
        if (!custom || gen.length === 0)
            return ["matugen", "image", matugenProc._imagePath, "--source-color-index", "0", "-m", Theming.effectiveMode, "-t", MatusConfig.matugenType];
        var cmd = gen.replace(/\$wallpaper/g, _shq(matugenProc._imagePath)).replace(/\$mode/g, Theming.effectiveMode).replace(/\$output/g, _shq(_quickshellColorsPath));
        return ["sh", "-c", cmd];
    }

    // Strip file:// prefix, preserve case (for matugen + storage on case-sensitive FS).
    function _cleanPath(p) {
        var s = _asString(p);
        if (s.indexOf("file://") === 0)
            s = s.substring(7);
        return s;
    }

    // Comparison key: file:// stripped + lowercased.
    function _key(p) {
        return _cleanPath(p).toLowerCase();
    }

    function _asString(p) {
        if (typeof p === "string")
            return p;
        return p && p.toString ? p.toString() : "";
    }

    // POSIX single-quote escape: wraps s in '...' with embedded ' turned to '\''.
    function _shq(s) {
        return "'" + s.replace(/'/g, "'\\''") + "'";
    }

    Component.onCompleted: _maybeStartupMatugen()

    // Reload-safe: if config finishes loading after the service is constructed.
    Connections {
        function onConfigLoadedChanged() {
            _maybeStartupMatugen();
        }

        target: MatusConfig
    }

    // Theme toggle / settings mode change → recolor current wallpaper in the new mode.
    Connections {
        function onRecolorRequested() {
            recolor();
        }

        target: Theming
    }

    // matugen recolor process. Captures stderr so failures (corrupt image, missing
    // file, config errors) surface in the log instead of dying silently.
    Process {
        id: matugenProc

        property string _imagePath
        property string _processedPath
        property string _processedMode
        property string _stderrText

        running: false
        command: root._buildGeneratorCommand()

        stdout: SplitParser {
            onRead: line => {
                if (MatusLogger.debug)
                    MatusLogger.log("Wp", (MatusConfig.useCustomGenerator && MatusConfig.wallpaperGenerator.length > 0 ? "custom: " : "matugen: ") + line.trim());
            }
        }

        stderr: StdioCollector {
            onStreamFinished: matugenProc._stderrText = this.text.trim()
        }
        onRunningChanged: if (running) {
            _processedPath = _imagePath;
            _processedMode = Theming.effectiveMode;
        }
        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("Wp", "recolor done: " + _processedPath);
            } else {
                var dp = _defaultPath();
                if (_processedPath !== dp) {
                    MatusLogger.warn("Wp", "recolor failed for \"" + _processedPath + "\", falling back to default");
                    _imagePath = dp;
                    running = true;
                    return;
                }
                MatusLogger.error("Wp", "recolor failed (exit " + exitCode + "): " + _stderrText);
            }
            // Re-run if a newer path or mode change was queued while we were running.
            if (_imagePath !== _processedPath || Theming.effectiveMode !== _processedMode)
                running = true;
        }
    }
}
