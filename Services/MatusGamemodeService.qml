pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core
import qs.Services

// Game Mode management service.
// Coordinates shell states (DND, keep awake, direct scanout fullscreen disable, CAVA, wallpaper)
// and applies Hyprland performance overrides via hypreval (`hl.config`).
// Restores all pre-gamemode shell and compositor states when disabled.
Item {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State (stashed pre-gamemode states) ---
    property bool prevDnd: false
    property bool prevKeepAwake: false
    property bool prevCava: true
    property bool prevWallpaper: true

    // True during startup restore — skips the pre-state stash (current values
    // are already gamemode-modified) and the boot OSD.
    property bool restoring: false

    function enable(): void {
        if (root.active)
            return;
        root.active = true;
    }

    function disable(): void {
        if (!root.active)
            return;
        root.active = false;
    }

    function toggle(): void {
        if (root.active)
            root.disable();
        else
            root.enable();
    }

    function setEnabled(enabled: bool): void {
        if (enabled)
            root.enable();
        else
            root.disable();
    }

    function isLocked(feature: string): bool {
        if (!root.active)
            return false;
        switch (feature) {
        case "dnd":
            return MatusConfig.gamemodeDnd;
        case "keepawake":
            return MatusConfig.gamemodeKeepAwake;
        case "cava":
            return MatusConfig.gamemodeCavaDisable;
        case "wallpaper":
            return MatusConfig.gamemodeWallpaperDisable;
        case "fullscreen":
            return MatusConfig.gamemodeDisableShellOnFullscreen;
        default:
            return false;
        }
    }

    function checkIpcLock(feature: string, label: string): string {
        if (!isLocked(feature))
            return "";
        var msg = label + " change blocked: locked by Game Mode";
        MatusLogger.warn("Ipc", msg);
        return msg;
    }

    function checkOsdLock(feature: string): bool {
        if (!isLocked(feature))
            return false;
        MatusOverlays.showTextOsd("sports_esports", "Locked by Game Mode");
        return true;
    }

    // Sidecar sync — makes Game Mode restart-safe (like the old gamemode.sh
    // gamemode.prev stash): a shell restart mid-game no longer strands the
    // Hyprland overrides or loses the pre-gamemode states.
    function persistState(): void {
        adapter.active = root.active;
        if (root.active) {
            adapter.prevDnd = root.prevDnd;
            adapter.prevKeepAwake = root.prevKeepAwake;
            adapter.prevCava = root.prevCava;
            adapter.prevWallpaper = root.prevWallpaper;
        }
    }

    function applyHyprlandOverrides(): void {
        var parts = [];

        if (MatusConfig.gamemodeHyprAnimations)
            parts.push("animations = { enabled = false }");

        var dec = [];
        if (MatusConfig.gamemodeHyprBlur)
            dec.push("blur = { enabled = false }");
        if (MatusConfig.gamemodeHyprShadows)
            dec.push("shadow = { enabled = false }");
        if (MatusConfig.gamemodeHyprOpaque)
            dec.push("active_opacity = 1, inactive_opacity = 1, fullscreen_opacity = 1");
        if (MatusConfig.gamemodeHyprGapsRounding)
            dec.push("rounding = 0");
        if (dec.length > 0)
            parts.push("decoration = { " + dec.join(", ") + " }");

        var gen = [];
        if (MatusConfig.gamemodeHyprTearing)
            gen.push("allow_tearing = true");
        if (MatusConfig.gamemodeHyprGapsRounding)
            gen.push("gaps_in = 0, gaps_out = 0");
        if (gen.length > 0)
            parts.push("general = { " + gen.join(", ") + " }");

        // Hardware Cursor is independent
        // Direct Scanout needs Hardware Cursor and Disable Shell on Fullscreen.
        if (MatusConfig.gamemodeHyprHwCursor)
            parts.push("cursor = { no_hardware_cursors = false }");
        if (MatusConfig.gamemodeEffectiveDirectScanout)
            parts.push("render = { direct_scanout = true }");

        if (parts.length > 0) {
            var luaScript = "hl.config({ " + parts.join(", ") + " })";
            Quickshell.execDetached(["hyprctl", "eval", luaScript]);
        }
    }

    function restoreHyprlandOverrides(): void {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    onActiveChanged: {
        if (root.active) {
            if (!root.restoring) {
                root.prevDnd = MatusConfig.dndEnabled;
                root.prevKeepAwake = MatusConfig.idleInhibited;
                root.prevCava = MatusCavaService.enabled;
                root.prevWallpaper = MatusWallpaperService.enabled;
            }

            if (MatusConfig.gamemodeDnd)
                MatusNotificationService.setDnd(true);
            if (MatusConfig.gamemodeKeepAwake)
                MatusConfig.idleInhibited = true;
            if (MatusConfig.gamemodeDisableShellOnFullscreen)
                MatusConfig.disableShellOnFullscreen = true;
            if (MatusConfig.gamemodeCavaDisable)
                MatusCavaService.enabled = false;
            if (MatusConfig.gamemodeWallpaperDisable)
                MatusWallpaperService.enabled = false;

            root.applyHyprlandOverrides();
            if (!root.restoring)
                MatusOverlays.showTextOsd("sports_esports", "Game Mode ON");
            MatusLogger.log("Game", "Game Mode enabled (shell + Hyprland overrides applied)");
        } else {
            if (MatusConfig.gamemodeDnd)
                MatusNotificationService.setDnd(root.prevDnd);
            if (MatusConfig.gamemodeKeepAwake)
                MatusConfig.idleInhibited = root.prevKeepAwake;
            MatusConfig.disableShellOnFullscreen = false;
            if (MatusConfig.gamemodeCavaDisable)
                MatusCavaService.enabled = root.prevCava;
            if (MatusConfig.gamemodeWallpaperDisable)
                MatusWallpaperService.enabled = root.prevWallpaper;

            root.restoreHyprlandOverrides();
            MatusOverlays.showTextOsd("sports_esports", "Game Mode OFF");
            MatusLogger.log("Game", "Game Mode disabled (shell + Hyprland states restored)");
        }
        root.persistState();
    }

    // Startup restore — re-activates Game Mode if the shell restarted while it
    // was on. Re-applies shell overrides (idleInhibited is transient and resets
    // on boot) and idempotently re-applies the Hyprland overrides.
    Component.onCompleted: {
        if (!adapter.active)
            return;
        root.prevDnd = adapter.prevDnd;
        root.prevKeepAwake = adapter.prevKeepAwake;
        root.prevCava = adapter.prevCava;
        root.prevWallpaper = adapter.prevWallpaper;
        root.restoring = true;
        root.enable();
        root.restoring = false;
        MatusLogger.log("Game", "Game Mode restored after shell restart");
    }

    // hyprctl reload wipes eval'd config overrides — re-apply while active
    // (same pattern as MatusConfig's layer-rule restore).
    Connections {
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.active)
                root.applyHyprlandOverrides();
        }

        target: Hyprland
    }

    // Restart-safe state sidecar (pattern from MatusConfig's settings FileView).
    FileView {
        id: stateFile

        property bool _fileLoaded: false

        path: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/Matushell/gamemode-state.json"
        // preload would start an async read at path-set, defeating the blocking
        // read that must populate the adapter before Component.onCompleted.
        preload: false
        blockLoading: true
        onLoaded: {
            _fileLoaded = true;
        }
        onAdapterUpdated: {
            if (_fileLoaded)
                writeAdapter();
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                _fileLoaded = true;
                writeAdapter();
            }
        }

        JsonAdapter {
            id: adapter

            property bool active: false
            property bool prevDnd: false
            property bool prevKeepAwake: false
            property bool prevCava: true
            property bool prevWallpaper: true
        }
    }
}
