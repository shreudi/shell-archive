pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import qs.Core
import qs.Services

Item {
    id: root

    // --- Public API ---

    property bool enabled: true

    // Live carousel preview: WallpaperContent shows this instead of the applied
    // wallpaper while set
    property string previewPath: ""
    readonly property string currentPath: MatusConfig.wallpaper.path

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

    // [{text, value}] for MatusSplitButton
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
    readonly property int thumbDecodeSize: 400

    // True for video/GIF sources walld renders them
    readonly property var animatedExtensions: ["mp4", "m4v", "mkv", "webm", "mov", "avi", "gif"]

    // True when eco gating should pause walld playback: power-saver profile or
    // a discharging laptop battery
    readonly property bool ecoPauseActive: {
        if (MatusPowerProfileService.available && MatusPowerProfileService.activeProfile === "power-saver")
            return true;
        return MatusBatteryService.isPresent && MatusBatteryService.status === "Discharging";
    }

    // --- Skwd-Walld Integration ---

    property bool walldAvailable: false
    property bool walldConnected: false
    property string walldAppliedPath: ""
    property bool walldRenderReady: false
    property bool walldApplyPending: false
    // Renderer failed after walld accepted the apply
    property bool walldDegraded: false

    // True while walld playback should be paused (lock, screen-off, eco,
    // previewing)
    readonly property bool walldPlaybackPaused: !enabled || MatusLockService.locked || MatusIdleService.screenIsOff || ecoPauseActive || previewPath.length > 0

    // True while walld was fully unloaded at our request (parallax / disabled)
    property bool walldUnloaded: false

    // --- Wallpaper Engine ---

    property var weItems: []
    property var weItemMap: ({})
    property bool weAvailable: false
    property bool weLoaded: false
    property string weWorkshopDir: ""
    property string weError: ""

    // Walld owns the desktop while this hold, WallpaperContent unmaps its
    // surface and walld's renderer presents beneath.
    readonly property bool walldRendering: walldConnected && !walldDegraded && !walldUnloaded && delegated(currentPath) && previewPath.length === 0 && (walldRenderReady || walldApplyPending)

    // Whether the current apply may use the configured transition
    property bool applyUsesTransition: true

    // --- Local State ---

    // Thumbnail cache (~/.cache/matushell/wallthumbs): keyed by djb2 hash
    readonly property string cacheBase: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "")

    // Resolved still image of the applied wallpaper
    property string stillImageUrl: ""

    // Fired when the daemon finishes generating a wallpaper's thumbnails
    signal thumbReady(string path)

    // Fired when skwd-walld confirms a video wallpaper has been applied
    signal walldApplied(string path, string output)

    // Fired when the daemon fails a video apply (walld missing/dead)
    signal walldApplyFailed(string path, string error)

    // --- Public Functions ---

    // Dedupes by normalised path.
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
    // the color scheme
    function applyWallpaper(path, useTransition) {
        var clean = cleanPath(path);
        if (!clean || clean.length === 0) {
            MatusLogger.warn("Wp", "applyWallpaper called with empty path");
            return;
        }
        applyUsesTransition = useTransition === true;
        // Hold the live preview palette first the hold releases when the new
        // palette lands, without it the shell would flash back to the old
        // applied colors for the whole recolor
        MatusMatugenService.holdPreview();
        MatusConfig.wallpaper.path = "file://" + clean;
        MatusMatugenService.startupRecolorDone = true; // an apply counts as the startup recolor
        Theming.clearModeOverride(); // clear session override so persisted preference applies
        MatusLogger.log("Wp", "Running color generator on \"" + clean + "\"");
        MatusMatugenService.recolor();

        // Delegated, hold the preview until walld confirms the apply
        if (delegated(clean)) {
            applyToWalld(clean, useTransition === true);
        } else {
            previewPath = "";
        }
    }

    // Shows a wallpaper on the background for preview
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
        if (delegated(currentPath))
            applyToWalld(currentPath, false);
    }

    // Case-insensitive, protocol-agnostic.
    function isCurrentWallpaper(path) {
        var a = cleanPath(root.currentPath);
        var b = cleanPath(path);
        if (!a || !b)
            return false;
        if (a.toLowerCase() === b.toLowerCase())
            return true;
        if (isWallpaperEngine(a) && isWallpaperEngine(b)) {
            var idA = extractWeId(a);
            var idB = extractWeId(b);
            return idA.length > 0 && idA === idB;
        }
        return false;
    }

    function isWallpaperEngine(path) {
        var s = cleanPath(path);
        if (!s || s.length === 0)
            return false;
        if (s.indexOf("we:") === 0)
            return true;
        if (s.indexOf("/431960/") !== -1 && extractWeId(s).length > 0)
            return true;
        if (s.endsWith("project.json"))
            return true;
        return Boolean(root.weItemMap[s]);
    }

    function extractWeId(path) {
        var s = cleanPath(path);
        if (!s || s.length === 0)
            return "";
        if (s.indexOf("we:") === 0)
            return s.substring(3);
        if (s.endsWith("/project.json"))
            s = s.substring(0, s.length - 13);
        var lastSlash = s.lastIndexOf("/");
        var cand = lastSlash >= 0 ? s.substring(lastSlash + 1) : s;
        return /^\d+$/.test(cand) ? cand : "";
    }

    function weItemFor(path) {
        var s = cleanPath(path);
        if (!s)
            return null;
        if (root.weItemMap[s])
            return root.weItemMap[s];
        var id = extractWeId(s);
        if (id && root.weItemMap[id])
            return root.weItemMap[id];
        return null;
    }

    function wePreviewPathFor(path) {
        var clean = cleanPath(path);
        var item = weItemFor(clean);
        if (item) {
            if (item.thumb && item.thumb.length > 0)
                return item.thumb;
            if (item.preview && item.preview.length > 0)
                return item.preview;
        }
        var id = extractWeId(clean);
        if (id && id.length > 0) {
            var cachedThumb = cacheBase + "/skwd-wall-v2/we-thumbs/" + id + ".webp";
            return cachedThumb;
        }
        return clean;
    }

    function refreshWallpaperEngine(customDir) {
        if (!MatusDaemonService.isConnected)
            return;
        var dir = customDir !== undefined ? customDir : (MatusConfig.wallpaper.weWorkshopDir || "");
        MatusDaemonService.send("skwd_we_list", dir.length > 0 ? {
            "dir": dir
        } : {});
    }

    function isAnimated(path) {
        var s = asString(path);
        if (isWallpaperEngine(s))
            return true;
        var dot = s.lastIndexOf(".");
        if (dot < 0)
            return false;
        return animatedExtensions.indexOf(s.substring(dot + 1).toLowerCase()) !== -1;
    }

    // Delegated wallpaper: skwd renders EVERYTHING (stills, GIFs, videos)
    function delegated(path) {
        return enabled && MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.parallaxEnabled;
    }

    // Pauses/resumes walld playback via the shell's gating (lock, screen-off,
    // eco, previewing)
    function syncWalldPause() {
        if (!walldConnected)
            return;
        MatusDaemonService.send("skwd_set_paused", {
            "paused": walldPlaybackPaused,
            "output": "*"
        });
    }

    function applyToWalld(path, useTransition) {
        var clean = cleanPath(path);
        if (!clean || clean !== cleanPath(currentPath) || !delegated(clean))
            return;
        walldUnloaded = false;
        walldApplyPending = true;
        walldRenderReady = false;
        var params = {
            "path": clean,
            "output": "*",
            "mute": true,
            // only hub wallpaper picker use transitions
            "no_transition": useTransition !== true,
            "notify": false
        };
        if (isWallpaperEngine(clean)) {
            var weId = extractWeId(clean);
            if (weId.length > 0)
                params.we_id = weId;
        }
        // transition:true FORCES the transition regardless of walld's own config
        if (useTransition === true) {
            params.transition = true;
            params.transition_shader = MatusConfig.wallpaper.skwdTransition;
        }
        MatusDaemonService.send("skwd_apply", params);
    }

    // Fully unloads walld
    function shutdownWalld() {
        walldUnloaded = true;
        walldApplyPending = false;
        walldRenderReady = false;
        if (!walldConnected && !walldAvailable)
            return;
        MatusLogger.log("Wp", "Unloading walld (VRAM reclaim)");
        MatusDaemonService.send("skwd_shutdown", {});
    }

    // Undoes shutdownWalld, the daemon respawns walld
    function resumeWalld() {
        if (!walldUnloaded)
            return;
        walldUnloaded = false;
        MatusLogger.log("Wp", "Resuming walld");
        MatusDaemonService.send("skwd_resume", {});
    }

    // Walld is wanted whenever delegation holds
    function syncWalldUnload() {
        if (delegated(currentPath)) {
            resumeWalld();
            if (!walldRenderReady && !walldApplyPending)
                applyToWalld(currentPath, false);
        } else if (walldConnected || !walldUnloaded) {
            shutdownWalld();
        }
    }

    // Path of the still image representing a wallpaper
    function previewPathFor(path) {
        var clean = cleanPath(path);
        if (isWallpaperEngine(clean))
            return wePreviewPathFor(clean);
        if (!isAnimated(clean))
            return clean;
        return thumbDir + "/" + thumbKey(clean) + "_preview.jpg";
    }

    function previewUrlFor(path) {
        return "file://" + previewPathFor(path);
    }

    // Recomputes stillImageUrl
    function refreshStillImageUrl(force) {
        var p = resolvedPath();
        var url = enabled && MatusConfig.wallpaper.enabled && p.length > 0 ? previewUrlFor(p) : "";
        if (!force && url === stillImageUrl)
            return;
        stillImageUrl = "";
        stillImageUrl = url;
    }

    function thumbKey(path) {
        return hashPath(cleanPath(path));
    }

    function thumbPath(path) {
        return thumbDir + "/" + thumbKey(path) + ".jpg";
    }

    function thumbUrl(path) {
        var clean = cleanPath(path);
        if (isWallpaperEngine(clean))
            return previewUrlFor(clean);
        return "file://" + thumbPath(path);
    }

    // Fire-and-forget thumbnail generation via daemon
    function ensureThumb(sourcePath) {
        var clean = cleanPath(sourcePath);
        if (!clean || isWallpaperEngine(clean))
            return;
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("ensure_thumb", {
                "path": clean
            });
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

    // Strip file://, URL-decode, and strip trailing slashes — must mirror backend CleanPath
    // (matugen/hash.go) or thumb cache keys diverge between the sides.
    function cleanPath(p) {
        var s = asString(p);
        if (s.indexOf("file://") === 0)
            s = s.substring(7);
        try {
            s = decodeURIComponent(s);
        } catch (e) {}
        while (s.endsWith("/"))
            s = s.slice(0, -1);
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

    // --- Listeners & Timers ---

    Component.onCompleted: {
        refreshStillImageUrl(false);
        if (MatusDaemonService.isConnected) {
            MatusDaemonService.send("skwd_status", {});
            refreshWallpaperEngine();
        }
        syncWalldUnload();
    }

    onCurrentPathChanged: {
        refreshStillImageUrl(false);
        syncWalldUnload();
    }

    onEnabledChanged: {
        refreshStillImageUrl(false);
        syncWalldUnload();
    }

    onWalldPlaybackPausedChanged: syncWalldPause()

    // When wallpaper is disabled unload walld
    Connections {
        function onEnabledChanged() {
            refreshStillImageUrl(false);
            syncWalldUnload();
        }

        // When parallax is enabled unload walld
        function onParallaxEnabledChanged() {
            syncWalldUnload();
        }

        function onWeWorkshopDirChanged() {
            root.refreshWallpaperEngine();
        }

        target: MatusConfig.wallpaper
    }

    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected) {
                MatusDaemonService.send("skwd_status", {});
                root.refreshWallpaperEngine();
                return;
            }
            root.walldConnected = false;
            root.walldAvailable = false;
            root.walldAppliedPath = "";
            root.walldRenderReady = false;
            root.walldApplyPending = false;
            root.weAvailable = false;
            root.weLoaded = false;
            root.weError = "";
            root.weItems = [];
            root.weItemMap = ({});
        }

        function onMessageReceived(type, data) {
            if (type === "thumb_ready" && data && data.path) {
                root.thumbReady(data.path);
                if (cleanPath(data.path) === cleanPath(resolvedPath()))
                    root.refreshStillImageUrl(true);
            } else if (type === "skwd_we_list_reply" && data) {
                if (!data.ok) {
                    root.weError = data.error || "Invalid workshop directory: must contain steamapps/workshop/content/431960";
                    root.weItems = [];
                    root.weItemMap = ({});
                    root.weAvailable = false;
                    root.weLoaded = true;
                    MatusLogger.warn("Wp", "Failed to load Wallpaper Engine items: " + root.weError);
                    return;
                }
                root.weError = "";
                root.weItems = data.items || [];
                root.weWorkshopDir = data.dir || "";
                var map = {};
                for (var i = 0; i < root.weItems.length; i++) {
                    var itm = root.weItems[i];
                    if (!itm)
                        continue;
                    if (itm.id) {
                        map[itm.id] = itm;
                        map["we:" + itm.id] = itm;
                    }
                    if (itm.path)
                        map[itm.path] = itm;
                }
                root.weItemMap = map;
                root.weAvailable = Boolean(data.ok && root.weItems && root.weItems.length > 0);
                root.weLoaded = true;
                MatusLogger.log("Wp", "Loaded " + root.weItems.length + " Wallpaper Engine items from " + root.weWorkshopDir);
                if (root.isWallpaperEngine(root.currentPath)) {
                    root.refreshStillImageUrl(true);
                    root.thumbReady(root.currentPath);
                }
            } else if (type === "skwd_status" && data) {
                root.walldAvailable = Boolean(data.available);
                root.walldConnected = Boolean(data.connected);
                if (!root.walldConnected) {
                    root.walldRenderReady = false;
                    root.walldApplyPending = false;
                }
                var outList = Array.isArray(data.outputs) ? data.outputs : (data.outputs && Array.isArray(data.outputs.outputs) ? data.outputs.outputs : null);
                if (outList && outList.length > 0) {
                    var outPath = outList[0].current || outList[0].path || "";
                    if (outPath.length > 0) {
                        root.walldAppliedPath = cleanPath(outPath);
                        // Outputs report walld's active render assignment.
                        root.walldRenderReady = true;
                        root.walldDegraded = false;
                        root.walldApplied(cleanPath(outPath), outList[0].name || "*");
                    }
                }
                if (root.walldConnected && root.delegated(root.currentPath))
                    root.syncWalldPause();
                root.syncWalldUnload();
            } else if (type === "skwd_apply_reply" && data) {
                root.walldApplyPending = false;
                if (data.ok) {
                    root.walldAppliedPath = cleanPath(root.currentPath);
                    // Preview handoff: walld now presents the new wall beneath
                    // the held preview
                    if (root.previewPath.length > 0)
                        root.previewPath = "";
                    root.walldApplied(cleanPath(root.currentPath), "*");
                    // Walld may auto-play a freshly applied wall
                    if (root.walldPlaybackPaused)
                        root.syncWalldPause();
                } else {
                    MatusLogger.warn("Wp", "Walld apply failed: " + (data.error || "unknown error"));
                    if (root.previewPath.length > 0)
                        root.previewPath = "";
                    root.walldApplyFailed(cleanPath(root.currentPath), data.error || "unknown error");
                }
            } else if (type === "skwd_wall_applied" && data) {
                var appliedP = data.path || root.currentPath;
                if (appliedP) {
                    root.walldAppliedPath = cleanPath(appliedP);
                    root.walldRenderReady = true;
                    root.walldDegraded = false;
                    root.walldApplied(cleanPath(appliedP), data.output || "*");
                    if (root.walldPlaybackPaused)
                        root.syncWalldPause();
                }
            } else if (type === "skwd_wall_apply_result" && data) {
                if (data.ok) {
                    root.walldAppliedPath = cleanPath(root.currentPath);
                    root.walldApplied(cleanPath(root.currentPath), data.output || "*");
                } else {
                    // Async renderer failure AFTER walld accepted the apply
                    root.walldDegraded = true;
                    root.walldRenderReady = false;
                    root.walldApplyFailed(cleanPath(root.currentPath), data.error || data.detail || "apply failed");
                }
            }
        }

        target: MatusDaemonService
    }
}
