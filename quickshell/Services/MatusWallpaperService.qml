pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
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

    // True for video/GIF sources — walld renders them; the extracted frame
    // doubles as their poster/still everywhere in QML.
    // Keep the extension list in sync with animatedExts
    // (backend/internal/matugen/animated.go) — the daemon branches thumb
    // generation on it and the cache keys must agree.
    readonly property var animatedExtensions: ["mp4", "m4v", "mkv", "webm", "mov", "avi", "gif"]

    // True when eco gating should pause walld playback: power-saver profile or
    // a discharging laptop battery, honored only with a persisted "performance"
    // animatedMode (deprecated UI — a stale value must not strand playback).
    readonly property bool ecoPauseActive: {
        if (MatusConfig.wallpaper.animatedMode !== "performance")
            return false;
        if (MatusPowerProfileService.available && MatusPowerProfileService.activeProfile === "power-saver")
            return true;
        return MatusBatteryService.isPresent && MatusBatteryService.status === "Discharging";
    }

    // --- Skwd-Walld Integration ---

    // True when skwd-walld daemon is available and running on the system.
    property bool walldAvailable: false
    property bool walldConnected: false
    // Path walld last confirmed applied (skwd_wall_applied / outputs state).
    property string walldAppliedPath: ""
    // Walld confirmed its renderer is actually presenting the applied wall.
    property bool walldRenderReady: false
    // An skwd_apply is in flight; keeps the QML surface hidden through the swap
    // so the old wallpaper never flashes between unmap and render.
    property bool walldApplyPending: false
    // Renderer failed after walld accepted the apply — the QML surface re-maps
    // and the poster frame shows (never a black desktop over a dead renderer).
    property bool walldDegraded: false

    // True while walld playback should be paused (lock, screen-off, eco,
    // previewing). Stills no-op the pause; the uniform re-assert keeps gating
    // type-agnostic.
    readonly property bool walldPlaybackPaused: !enabled || MatusLockService.locked || MatusIdleService.screenIsOff || ecoPauseActive || previewPath.length > 0

    // True while walld was fully unloaded at our request (parallax / disabled):
    // renderer VRAM freed, the still frame shows instead.
    property bool walldUnloaded: false

    // Walld owns the desktop while this holds: WallpaperContent unmaps its
    // surface and walld's renderer presents beneath. A pending apply keeps the
    // surface hidden through the swap — unless walld itself is down (apply
    // booting it), where the mapped poster bridges the gap.
    readonly property bool walldRendering: walldConnected && !walldDegraded && !walldUnloaded && delegated(currentPath) && previewPath.length === 0 && (walldRenderReady || walldApplyPending)

    // Whether the current apply may use the configured transition; WallpaperContent
    // resolves the QML entrance from this and applyToWalld the walld-side one.
    // Defaults true so a boot layer entrance keeps its configured fade/zoom.
    property bool applyUsesTransition: true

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
    function applyWallpaper(path, useTransition) {
        var clean = cleanPath(path);
        if (!clean || clean.length === 0) {
            MatusLogger.warn("Wp", "applyWallpaper called with empty path");
            return;
        }
        // Entrance intent first: WallpaperContent reads this synchronously when
        // the path change below re-runs showCurrent. Hub picker applies
        // transition; launcher/IPC applies are instant — their preview already
        // shows the target, so animating like-for-like pixels is noise.
        applyUsesTransition = useTransition === true;
        // Hold the live preview palette first — the hold releases when the new
        // palette lands; without it the shell would flash back to the old
        // applied colors for the whole recolor (post-hooks included).
        MatusMatugenService.holdPreview();
        MatusConfig.wallpaper.path = "file://" + clean;
        MatusMatugenService.startupRecolorDone = true; // an apply counts as the startup recolor
        Theming.clearModeOverride(); // clear session override so persisted preference applies
        MatusLogger.log("Wp", "Running color generator on \"" + clean + "\"");
        MatusMatugenService.recolor();

        // Delegated: hold the preview until walld confirms the apply (handler
        // below) — the swap happens entirely beneath the hidden surface, so no
        // old-wallpaper flash. Non-delegated: drop it now; the QML layer itself
        // renders the applied wallpaper.
        if (delegated(clean)) {
            applyToWalld(clean, useTransition === true);
        } else {
            previewPath = "";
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

    // Video: animated but not GIF. Both delegate to skwd-walld; the distinction
    // remains for picker chips and parallax gating copy.
    function isVideo(path) {
        if (!isAnimated(path))
            return false;
        return !asString(path).toLowerCase().endsWith(".gif");
    }

    // Delegated wallpaper: skwd renders EVERYTHING (stills, GIFs, videos)
    // beneath the shell surface. Type-agnostic — the QML layer only renders
    // for parallax (stills only), previews, and the failure fallback. Both
    // enable flags gate: the manager toggle (persisted) and the session flag
    // (Game Mode / WallpaperIpc). The path param keeps call sites readable.
    function delegated(path) {
        return enabled && MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.parallaxEnabled;
    }

    // Pauses/resumes walld playback via the shell's gating (lock, screen-off,
    // eco, previewing). Only meaningful while connected; reconnect re-asserts
    // via the skwd_status handler.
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
        // Only the APPLIED wallpaper may delegate: superseded layers re-evaluate
        // on walld state flips and must never re-apply their old source.
        if (!clean || clean !== cleanPath(currentPath) || !delegated(clean))
            return;
        // An apply is render intent: drop the unload flag (daemon mirrors this
        // in handleApply) and hold the surface hidden through the swap.
        walldUnloaded = false;
        walldApplyPending = true;
        walldRenderReady = false;
        var params = {
            "path": clean,
            "output": "*",
            "mute": true,
            // Previews make applies like-for-like — only Hub picker applies
            // (useTransition) earn walld's transition.
            "no_transition": useTransition !== true,
            "notify": false
        };
        // transition:true FORCES the transition regardless of walld's own config
        // (enabled/performance-mode only gate the un-overridden path); the
        // shader is pinned so walld's config default ("random") never wins.
        // Unknown names degrade to plain fade upstream — never an error.
        if (useTransition === true) {
            params.transition = true;
            params.transition_shader = MatusConfig.wallpaper.skwdTransition;
        }
        MatusDaemonService.send("skwd_apply", params);
    }

    // Fully unloads walld (non-delegated wallpaper / disabled): frees the
    // renderer's VRAM. The extracted still frame shows instead; resumeWalld
    // brings it back.
    function shutdownWalld() {
        walldUnloaded = true;
        walldApplyPending = false;
        walldRenderReady = false;
        if (!walldConnected && !walldAvailable)
            return;
        MatusLogger.log("Wp", "Unloading walld (VRAM reclaim)");
        MatusDaemonService.send("skwd_shutdown", {});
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

    // Walld is wanted whenever delegation holds (any type, parallax off);
    // previews never route here — browse pauses keep walld warm.
    function syncWalldUnload() {
        if (delegated(currentPath)) {
            resumeWalld();
        } else if (walldConnected || !walldUnloaded) {
            shutdownWalld();
        }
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

    onCurrentPathChanged: {
        refreshStillImageUrl(false);
        syncWalldUnload();
    }

    onEnabledChanged: {
        refreshStillImageUrl(false);
        syncWalldUnload();
    }

    onWalldPlaybackPausedChanged: syncWalldPause()

    // Wallpaper manager / parallax toggles re-classify delegation: manager off
    // or parallax on unloads walld (nothing delegated to render); flipping back
    // resumes it (daemon respawns and reconciliation re-applies). Manager off
    // also blanks the still image, matching Game Mode's degrade.
    Connections {
        function onEnabledChanged() {
            refreshStillImageUrl(false);
            syncWalldUnload();
        }

        function onParallaxEnabledChanged() {
            syncWalldUnload();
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
            // stale state would keep the wallpaper surface hidden over a dead
            // walld until the daemon returns. Flipping these off re-maps the
            // QML surface over the poster frame.
            root.walldConnected = false;
            root.walldAvailable = false;
            root.walldAppliedPath = "";
            root.walldRenderReady = false;
            root.walldApplyPending = false;
        }

        function onMessageReceived(type, data) {
            if (type === "thumb_ready" && data && data.path) {
                root.thumbReady(data.path);
                if (cleanPath(data.path) === cleanPath(resolvedPath()))
                    root.refreshStillImageUrl(true);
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
                    // the held preview — drop it so the surface unmaps onto
                    // fresh pixels (render readiness lands via wall_applied).
                    if (root.previewPath.length > 0)
                        root.previewPath = "";
                    root.walldApplied(cleanPath(root.currentPath), "*");
                    // Walld may auto-play a freshly applied wall: re-assert the
                    // gating state so a restart race can never leave decoding
                    // unpaused behind the lock/screen-off/eco.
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
                    // Walld's own applied event: the renderer is presenting.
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
                    // Async renderer failure AFTER walld accepted the apply:
                    // re-map the QML surface or it stays hidden over a dead
                    // renderer (persistent black desktop). walld reports the
                    // reason in "detail", not "error".
                    root.walldDegraded = true;
                    root.walldRenderReady = false;
                    root.walldApplyFailed(cleanPath(root.currentPath), data.error || data.detail || "apply failed");
                }
            }
        }

        target: MatusDaemonService
    }
}
