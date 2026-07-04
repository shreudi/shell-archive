pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import qs.Core

Item {
    id: root

    // Current persisted wallpaper (file:// URL, or "" when unset).
    readonly property string currentPath: MatusConfig.wallpaperPath

    // Resolved scan directory: user override, else ~/Pictures/Wallpapers.
    readonly property string effectiveDirectory: {
        var dir = MatusConfig.wallpaperDirectory;
        if (dir && dir.length > 0)
            return dir;
        var pics = StandardPaths.standardLocations(StandardPaths.PicturesLocation);
        return (pics && pics.length > 0 ? pics[0] : "") + "/Wallpapers";
    }

    // Apply a wallpaper: persist its path and regenerate the matugen color scheme.
    // matugen reads ~/.config/matugen/config.toml and writes the quickshell.json
    // cache that Theming.qml watches — closing the recolor loop without extra wiring.
    function applyWallpaper(path) {
        var clean = _cleanPath(path);
        if (!clean || clean.length === 0) {
            MatusLogger.warn("Wp", "applyWallpaper called with empty path");
            return;
        }
        MatusConfig.wallpaperPath = "file://" + clean;
        Quickshell.execDetached(["matugen", "image", clean]);
        MatusLogger.log("Wp", "Applied wallpaper: " + clean);
    }

    // True if path matches the current wallpaper (case-insensitive, protocol-agnostic).
    function isCurrentWallpaper(path) {
        var a = _key(root.currentPath);
        var b = _key(path);
        return a.length > 0 && a === b;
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
}
