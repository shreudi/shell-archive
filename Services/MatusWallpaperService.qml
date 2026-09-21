pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import qs.Core
import qs.Services

Item {
    id: root

    // --- Public API ---

    // Service-level enable toggle. Set false by WallpaperIpc or Game Mode to unload wallpaper surfaces.
    property bool enabled: true

    // Live carousel preview: WallpaperContent shows this instead of the applied
    // wallpaper while set. Never persisted; the previewed path also drives the
    // live color preview in MatusMatugenService (dry-run palette for
    // Theming, no file writes).
    property string previewPath: ""

    // file:// URL, or "" when unset.
    readonly property string currentPath: MatusConfig.wallpaper.path

    // Active folder index in the picker (ephemeral, resets to 0 on restart).
    property int selectedDirectoryIndex: 0

    // Normalized user-added directories (file:// stripped for internal use).
    readonly property var directories: {
        var dirs = MatusConfig.wallpaper.directories;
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
    readonly property string currentLinkPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation).toString().replace(/^file:\/\//, "") + "/matushell/current"

    // --- Local State ---

    // Thumbnail cache (~/.cache/matushell/wallthumbs): keyed by djb2 hash of absolute
    // path (no content hash — wallpapers are write-once; rm -rf the dir to force regen).
    // First picker open misses and warms the cache, subsequent opens hit instantly.
    readonly property string cacheBase: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "")
    readonly property string thumbSize: "400"
    readonly property string thumbScript: Qt.resolvedUrl("../scripts/internal/wallthumb.sh").toString().replace(/^file:\/\//, "")

    // --- Public Functions ---

    // Dedupes by normalized path.
    function addDirectory(path) {
        var clean = cleanPath(path);
        if (!clean)
            return;
        var dirs = MatusConfig.wallpaper.directories.slice();
        for (var i = 0; i < dirs.length; i++) {
            if (cleanPath(dirs[i]) === clean)
                return;
        }
        dirs.push(clean);
        MatusConfig.wallpaper.directories = dirs;
        root.selectedDirectoryIndex = dirs.length - 1;
        MatusLogger.log("Wp", "Added wallpaper dir: " + clean);
    }

    // Clamps selectedDirectoryIndex.
    function removeDirectory(index) {
        var dirs = MatusConfig.wallpaper.directories.slice();
        if (index < 0 || index >= dirs.length)
            return;
        dirs.splice(index, 1);
        MatusConfig.wallpaper.directories = dirs;
        root.selectedDirectoryIndex = Math.max(0, Math.min(root.selectedDirectoryIndex, dirs.length - 1));
        MatusLogger.log("Wp", "Removed wallpaper dir at index " + index);
    }

    function selectDirectory(index) {
        var dirs = root.directories;
        root.selectedDirectoryIndex = Math.max(0, Math.min(index, dirs.length - 1));
    }

    // Persists path, refreshes the current-wallpaper symlink, and regenerates
    // the color scheme (delegated to MatusMatugenService — it writes the
    // palette file which Theming.qml watches, closing the recolor loop).
    function applyWallpaper(path) {
        var clean = cleanPath(path);
        if (!clean || clean.length === 0) {
            MatusLogger.warn("Wp", "applyWallpaper called with empty path");
            return;
        }
        // Hold the live preview palette first — clearing previewPath below
        // would otherwise flash the shell back to the old applied colors for
        // the whole recolor (post-hooks included); the hold releases when the
        // new palette lands.
        MatusMatugenService.holdPreview();
        MatusConfig.wallpaper.path = "file://" + clean;
        // Clear before the recolor so the background transitions preview → applied in one step.
        previewPath = "";
        MatusMatugenService.startupRecolorDone = true; // an apply counts as the startup recolor
        Theming.clearModeOverride(); // clear session override so persisted preference applies
        updateCurrentLink(clean);
        MatusLogger.log("Wp", "Running color generator on \"" + clean + "\"");
        MatusMatugenService.recolor();
    }

    // Shows a wallpaper on the background without persisting or recoloring.
    // Same-path calls are skipped so re-seeding never re-crossfades — compared
    // against what's DISPLAYED (preview target, else applied), not the applied
    // path, otherwise scrolling back to the applied card couldn't revert the
    // active preview to it.
    function startPreview(path) {
        var clean = cleanPath(path);
        if (!clean || clean.length === 0)
            return;
        var displayed = previewPath.length > 0 ? cleanPath(previewPath) : cleanPath(currentPath);
        if (clean === displayed)
            return;
        previewPath = clean;
        MatusLogger.log("Wp", "Previewing wallpaper: " + clean);
    }

    // Reverts the background to the applied wallpaper (Escape / launcher close).
    function stopPreview() {
        if (previewPath.length === 0)
            return;
        previewPath = "";
        MatusLogger.log("Wp", "Stopped wallpaper preview");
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

    // Fire-and-forget thumbnail generation.
    function ensureThumb(sourcePath) {
        var clean = cleanPath(sourcePath);
        if (!clean)
            return;
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("ensure_thumb", {
                "path": clean
            });
        else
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
}
