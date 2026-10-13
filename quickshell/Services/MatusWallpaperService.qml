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

    // Square decode request for thumbnail views: matches the daemon's 400px max-dim
    // wallthumb cache
    readonly property int thumbDecodeSize: 400

    // True for video/GIF sources rendered live by AnimatedWallpaperLayer.
    // Keep the extension list in sync with animatedExts
    // (backend/internal/matugen/animated.go) — the daemon branches thumb
    // generation on it and the cache keys must agree.
    readonly property var animatedExtensions: ["mp4", "m4v", "mkv", "webm", "mov", "avi", "gif"]

    // True while the performance mode should hold the live player paused:
    // power-saver profile or a discharging laptop battery.
    readonly property bool ecoPauseActive: {
        if (!animatedCaps().eco)
            return false;
        if (MatusPowerProfileService.available && MatusPowerProfileService.activeProfile === "power-saver")
            return true;
        return MatusBatteryService.isPresent && MatusBatteryService.status === "Discharging";
    }

    // --- Skwd-Walld Integration ---

    // True when skwd-walld daemon is available and running on the system.
    property bool walldAvailable: false
    property bool walldConnected: false
    property string walldAppliedPath: ""

    // True while animated wallpaper playback should be paused via skwd-walld.
    readonly property bool walldPlaybackPaused: !enabled || MatusLockService.locked || MatusIdleService.screenIsOff || ecoPauseActive || previewPath.length > 0

    // True while walld was fully unloaded at our request (wallpaper disabled /
    // Game Mode): renderer VRAM freed, the extracted still frame shows instead.
    property bool walldUnloaded: false

    // --- Local State ---

    // Thumbnail cache (~/.cache/matushell/wallthumbs): keyed by djb2 hash of absolute
    // path (no content hash — wallpapers are write-once; rm -rf the dir to force regen).
    // First picker open misses and warms the cache, subsequent opens hit instantly.
    readonly property string cacheBase: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "")

    // Resolved still image of the applied wallpaper — the daemon-extracted
    // frame for animated sources, the file itself for statics. The one URL any
    // Image consumer can decode; binds StyleHome preview, BackgroundWidgets,
    // dither blurs, and the lockscreen background.
    property string stillImageUrl: ""

    // Fired when the daemon finishes generating a wallpaper's thumbnails —
    // cards refresh their failure fallbacks once the artifacts actually exist.
    signal thumbReady(string path)

    // Fired when skwd-walld confirms a video wallpaper has been applied.
    signal walldApplied(string path, string output)

    // Fired when the daemon fails a video apply (walld missing/dead) — live
    // layers keep the poster up as the still-frame degrade (plan fallback contract).
    signal walldApplyFailed(string path, string error)

    // Fired when walld playback is deliberately stopped (preview handoff) —
    // live layers drop readiness so the poster re-bridges the next apply.
    signal walldStopped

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
        MatusLogger.log("Wp", "Running color generator on \"" + clean + "\"");
        MatusMatugenService.recolor();

        // Delegate video wallpaper to skwd-walld if eligible, otherwise stop walld
        if (delegated(clean)) {
            applyToWalld(clean);
        } else if (walldConnected || walldAvailable) {
            stopWalld();
        }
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
        if (delegated(currentPath) && (walldConnected || walldAvailable))
            stopWalld();
    }

    // Reverts the background to the applied wallpaper (Escape / launcher close).
    function stopPreview() {
        if (previewPath.length === 0)
            return;
        previewPath = "";
        MatusLogger.log("Wp", "Stopped wallpaper preview");
        if (delegated(currentPath))
            applyToWalld(currentPath);
    }

    // Case-insensitive, protocol-agnostic.
    function isCurrentWallpaper(path) {
        var a = key(root.currentPath);
        var b = key(path);
        return a.length > 0 && a === b;
    }

    function isAnimated(path) {
        var s = asString(path);
        var dot = s.lastIndexOf(".");
        if (dot < 0)
            return false;
        return animatedExtensions.indexOf(s.substring(dot + 1).toLowerCase()) !== -1;
    }

    // Video: animated but not GIF — GIFs play in-shell via AnimatedImage;
    // videos delegate to skwd-walld.
    function isVideo(path) {
        if (!isAnimated(path))
            return false;
        return !asString(path).toLowerCase().endsWith(".gif");
    }

    // Delegated video wallpaper: offloaded to skwd-walld when available.
    // Parallax is still-only (picker/settings promise "Static & GIF only") —
    // a video under parallax degrades to its poster frame so the pan applies.
    function delegated(path) {
        return isVideo(path) && liveAllowed() && !MatusConfig.wallpaper.parallaxEnabled;
    }

    function syncWalldPause() {
        if (!walldConnected && !walldAvailable)
            return;
        MatusDaemonService.send("skwd_set_paused", {
            "paused": walldPlaybackPaused,
            "output": "*"
        });
    }

    function applyToWalld(path) {
        var clean = cleanPath(path);
        if (!clean || !delegated(clean))
            return;
        MatusDaemonService.send("skwd_apply", {
            "path": clean,
            "output": "*",
            "mute": true,
            "no_transition": true,
            "notify": false
        });
    }

    function stopWalld() {
        if (!walldConnected && !walldAvailable)
            return;
        MatusDaemonService.send("skwd_stop", {});
        root.walldStopped();
    }

    // Fully unloads walld (Game Mode / wallpaper-disable): frees the renderer's
    // VRAM. The extracted still frame shows instead; resumeWalld brings it back.
    function shutdownWalld() {
        walldUnloaded = true;
        if (!walldConnected && !walldAvailable)
            return;
        MatusLogger.log("Wp", "Unloading walld (VRAM reclaim)");
        MatusDaemonService.send("skwd_shutdown", {});
        root.walldStopped();
    }

    // Undoes shutdownWalld; the daemon respawns walld and reconciliation
    // re-applies the video once it reconnects.
    function resumeWalld() {
        if (!walldUnloaded)
            return;
        walldUnloaded = false;
        MatusLogger.log("Wp", "Resuming walld");
        MatusDaemonService.send("skwd_resume", {});
    }

    // Keeps the unload state in sync with the enabled toggle, including walld
    // respawns that raced an earlier shutdown request.
    function syncWalldUnload() {
        if (enabled) {
            resumeWalld();
        } else if (walldConnected || !walldUnloaded) {
            shutdownWalld();
        }
    }

    // Enforces the parallax still-only promise against walld state flips: boot
    // reconciliation re-applies a video even while parallax is enabled, so the
    // shell stops playback whenever a video is (or becomes) current under
    // parallax — the poster still shows instead. The disable-side re-apply is
    // handled by the fresh live layer's syncDelegation in WallpaperContent.
    function syncWalldParallaxStop() {
        if (!MatusConfig.wallpaper.parallaxEnabled || walldUnloaded)
            return;
        if (isVideo(currentPath))
            stopWalld();
    }

    // Playback policy: eco pause and whether live playback exists. animatedMode
    // is deprecated (settings row removed) — only a persisted "performance" eco
    // semantic is honored; a stale "static" must not strand video wallpapers on
    // still frames with no UI to re-enable playback.
    function animatedCaps() {
        if (MatusConfig.wallpaper.animatedMode === "performance")
            return {
                "eco": true,
                "live": true
            };
        return {
            "eco": false,
            "live": true
        };
    }

    function liveAllowed() {
        // Disabled wallpaper (Game Mode / WallpaperIpc) always degrades to the
        // extracted still — live playback only exists while enabled.
        return enabled && animatedCaps().live;
    }

    // Path of the still image representing a wallpaper: animated sources use
    // the daemon-extracted preview frame, statics the file itself. Feeds the
    // carousel desktop preview and the live player's poster frame.
    function previewPathFor(path) {
        var clean = cleanPath(path);
        if (!isAnimated(clean))
            return clean;
        return thumbDir + "/" + thumbKey(clean) + "_preview.jpg";
    }

    function previewUrlFor(path) {
        return "file://" + previewPathFor(path);
    }

    // Recomputes stillImageUrl. Force pulses an empty-then-set reassignment so
    // consumers' Image sources reload even when the URL string is unchanged
    // (same-value source sets are no-ops) — used on thumb_ready after a late
    // extraction lands.
    function refreshStillImageUrl(force) {
        var p = resolvedPath();
        var url = enabled && p.length > 0 ? previewUrlFor(p) : "";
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
        return "file://" + thumbPath(path);
    }

    // Fire-and-forget thumbnail generation via daemon.
    function ensureThumb(sourcePath) {
        var clean = cleanPath(sourcePath);
        if (!clean)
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
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("skwd_status", {});
        syncWalldUnload();
    }

    onCurrentPathChanged: refreshStillImageUrl(false)

    onEnabledChanged: {
        refreshStillImageUrl(false);
        syncWalldUnload();
    }

    onWalldPlaybackPausedChanged: syncWalldPause()

    // Enabling parallax demotes video wallpapers to their poster frame (see
    // delegated() and syncWalldParallaxStop).
    Connections {
        function onParallaxEnabledChanged() {
            if (MatusConfig.wallpaper.parallaxEnabled)
                syncWalldParallaxStop();
        }

        target: MatusConfig.wallpaper
    }

    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected) {
                MatusDaemonService.send("skwd_status", {});
                return;
            }
            // The daemon took walld down with it (supervisor.Stop on shutdown):
            // stale connected/available state would keep the wallpaper window
            // hidden over a dead walld until the daemon returns. Flipping
            // walldConnected off re-bridges every live layer's poster.
            root.walldConnected = false;
            root.walldAvailable = false;
            root.walldAppliedPath = "";
        }

        function onMessageReceived(type, data) {
            if (type === "thumb_ready" && data && data.path) {
                root.thumbReady(data.path);
                if (cleanPath(data.path) === cleanPath(resolvedPath()))
                    root.refreshStillImageUrl(true);
            } else if (type === "skwd_status" && data) {
                root.walldAvailable = Boolean(data.available);
                root.walldConnected = Boolean(data.connected);
                if (data.outputs && Array.isArray(data.outputs) && data.outputs.length > 0) {
                    var outPath = data.outputs[0].current || data.outputs[0].path || "";
                    if (outPath.length > 0) {
                        root.walldAppliedPath = cleanPath(outPath);
                        root.walldApplied(cleanPath(outPath), data.outputs[0].name || "*");
                    }
                }
                if (root.walldConnected && root.delegated(root.currentPath))
                    root.syncWalldPause();
                root.syncWalldUnload();
                root.syncWalldParallaxStop();
            } else if (type === "skwd_apply_reply" && data) {
                if (data.ok) {
                    root.walldAppliedPath = cleanPath(root.currentPath);
                    root.walldApplied(cleanPath(root.currentPath), "*");
                    // Walld may auto-play a freshly applied wall: re-assert the
                    // gating state so a restart race can never leave video
                    // decoding unpaused behind the lock/screen-off/eco.
                    if (root.walldPlaybackPaused)
                        root.syncWalldPause();
                } else {
                    MatusLogger.warn("Wp", "Walld apply failed: " + (data.error || "unknown error"));
                    root.walldApplyFailed(cleanPath(root.currentPath), data.error || "unknown error");
                }
            } else if (type === "skwd_wall_applied" && data) {
                var appliedP = data.path || root.currentPath;
                if (appliedP) {
                    root.walldAppliedPath = cleanPath(appliedP);
                    root.walldApplied(cleanPath(appliedP), data.output || "*");
                    if (root.walldPlaybackPaused)
                        root.syncWalldPause();
                }
            } else if (type === "skwd_wall_apply_result" && data) {
                if (data.ok) {
                    root.walldAppliedPath = cleanPath(root.currentPath);
                    root.walldApplied(cleanPath(root.currentPath), data.output || "*");
                } else {
                    // Async renderer failure AFTER walld accepted the apply:
                    // re-bridge the poster or the surface stays unmapped over a
                    // dead renderer (persistent black desktop).
                    root.walldApplyFailed(cleanPath(root.currentPath), data.error || "apply failed");
                }
            }
        }

        target: MatusDaemonService
    }
}
