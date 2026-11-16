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
            return
        root.active = true
    }

    function disable(): void {
        if (!root.active)
            return
        root.active = false
    }

    function toggle(): void {
        if (root.active)
            root.disable()
        else
            root.enable()
    }

    function setEnabled(enabled: bool): void {
        if (enabled)
            root.enable()
        else
            root.disable()
    }

    function isLocked(feature: string): bool {
        if (!root.active)
            return false
        switch (feature) {
        case "dnd":
            return MatusConfig.services.gamemode.dnd
        case "keepawake":
            return MatusConfig.services.gamemode.keepAwake
        case "cava":
            return MatusConfig.services.gamemode.cavaDisable
        case "wallpaper":
            return MatusConfig.services.gamemode.wallpaperDisable
        case "fullscreen":
            return MatusConfig.services.gamemode.disableShellOnFullscreen
        default:
            return false
        }
    }

    function checkIpcLock(feature: string, label: string): string {
        if (!isLocked(feature))
            return ""
        var msg = label + " change blocked: locked by Game Mode"
        MatusLogger.warn("Ipc", msg)
        return msg
    }

    function checkOsdLock(feature: string): bool {
        if (!isLocked(feature))
            return false
        MatusOverlays.showTextOsd("sports_esports", "Locked by Game Mode")
        return true
    }

    // Sidecar sync — makes Game Mode restart-safe (persisted in MatusState):
    // a shell restart mid-game no longer strands the Hyprland overrides or
    // loses the pre-gamemode states.
    function persistState(): void {
        if (!MatusState.stateLoaded)
            return
        MatusState.gamemodeActive = root.active
        if (root.active) {
            MatusState.gamemodePrevDnd = root.prevDnd
            MatusState.gamemodePrevKeepAwake = root.prevKeepAwake
            MatusState.gamemodePrevCava = root.prevCava
            MatusState.gamemodePrevWallpaper = root.prevWallpaper
        }
    }

    function applyHyprlandOverrides(): void {
        var parts = []

        if (MatusConfig.services.gamemode.hyprAnimations)
            parts.push("animations = { enabled = false }")

        var dec = []
        if (MatusConfig.services.gamemode.hyprBlur)
            dec.push("blur = { enabled = false }")
        if (MatusConfig.services.gamemode.hyprShadows)
            dec.push("shadow = { enabled = false }")
        if (MatusConfig.services.gamemode.hyprOpaque)
            dec.push("active_opacity = 1, inactive_opacity = 1, fullscreen_opacity = 1")
        if (MatusConfig.services.gamemode.hyprGapsRounding)
            dec.push("rounding = 0")
        if (dec.length > 0)
            parts.push("decoration = { " + dec.join(", ") + " }")

        var gen = []
        if (MatusConfig.services.gamemode.hyprTearing)
            gen.push("allow_tearing = true")
        if (MatusConfig.services.gamemode.hyprGapsRounding)
            gen.push("gaps_in = 0, gaps_out = 0")
        if (gen.length > 0)
            parts.push("general = { " + gen.join(", ") + " }")

        // Hardware Cursor is independent
        // Direct Scanout needs Hardware Cursor and Disable Shell on Fullscreen.
        if (MatusConfig.services.gamemode.hyprHwCursor)
            parts.push("cursor = { no_hardware_cursors = false }")
        if (MatusConfig.gamemodeEffectiveDirectScanout)
            parts.push("render = { direct_scanout = true }")

        if (parts.length > 0) {
            var luaScript = "hl.config({ " + parts.join(", ") + " })"
            Quickshell.execDetached(["hyprctl", "eval", luaScript])
        }
    }

    function restoreHyprlandOverrides(): void {
        // matus-keep: Hyprland configuration reload is a top-level IPC socket command
        // rather than a window/layout keybind dispatcher, so Quickshell.Hyprland.dispatch
        // cannot invoke it. execDetached runs asynchronously off-thread to avoid UI stalls.
        Quickshell.execDetached(["hyprctl", "reload"])
    }

    function restoreFromState(): void {
        if (!MatusState.stateLoaded || !MatusConfig.configLoaded)
            return
        if (MatusState.gamemodeActive && !root.active) {
            root.prevDnd = MatusState.gamemodePrevDnd
            root.prevKeepAwake = MatusState.gamemodePrevKeepAwake
            root.prevCava = MatusState.gamemodePrevCava
            root.prevWallpaper = MatusState.gamemodePrevWallpaper
            root.restoring = true
            root.enable()
            root.restoring = false
            MatusLogger.log("Game", "Game Mode restored after shell restart")
        }
    }

    Component.onCompleted: {
        if (MatusState.stateLoaded && MatusConfig.configLoaded)
            root.restoreFromState()
    }

    onActiveChanged: {
        if (root.active) {
            if (!root.restoring) {
                root.prevDnd = MatusNotificationService.dndEnabled
                root.prevKeepAwake = MatusState.idleInhibited
                root.prevCava = MatusCavaService.enabled
                root.prevWallpaper = MatusWallpaperService.enabled
            }

            if (MatusConfig.services.gamemode.dnd)
                MatusNotificationService.setDnd(true)
            if (MatusConfig.services.gamemode.keepAwake)
                MatusState.idleInhibited = true
            if (MatusConfig.services.gamemode.disableShellOnFullscreen)
                MatusState.disableShellOnFullscreen = true
            if (MatusConfig.services.gamemode.cavaDisable)
                MatusCavaService.enabled = false
            if (MatusConfig.services.gamemode.wallpaperDisable)
                MatusWallpaperService.enabled = false

            root.applyHyprlandOverrides()
            if (!root.restoring)
                MatusOverlays.showTextOsd("sports_esports", "Game Mode ON")
            MatusLogger.log("Game", "Game Mode enabled (shell + Hyprland overrides applied)")
        } else {
            if (MatusConfig.services.gamemode.dnd)
                MatusNotificationService.setDnd(root.prevDnd)
            if (MatusConfig.services.gamemode.keepAwake)
                MatusState.idleInhibited = root.prevKeepAwake
            MatusState.disableShellOnFullscreen = false
            if (MatusConfig.services.gamemode.cavaDisable)
                MatusCavaService.enabled = root.prevCava
            if (MatusConfig.services.gamemode.wallpaperDisable)
                MatusWallpaperService.enabled = root.prevWallpaper

            root.restoreHyprlandOverrides()
            MatusOverlays.showTextOsd("sports_esports", "Game Mode OFF")
            MatusLogger.log("Game", "Game Mode disabled (shell + Hyprland states restored)")
        }
        root.persistState()
    }

    // hyprctl reload wipes eval'd config overrides — re-apply while active
    // (same pattern as MatusConfig's layer-rule restore).
    Connections {
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.active)
                root.applyHyprlandOverrides()
        }

        target: Hyprland
    }

    Connections {
        function onStateLoadedChanged() {
            if (!MatusState.stateLoaded)
                return
            if (root.active)
                root.persistState()
            else if (MatusConfig.configLoaded)
                root.restoreFromState()
        }

        target: MatusState
    }

    Connections {
        function onConfigLoadedChanged() {
            if (MatusConfig.configLoaded) {
                if (!root.active) {
                    if (MatusState.stateLoaded)
                        root.restoreFromState()
                } else {
                    root.applyHyprlandOverrides()
                }
            }
        }

        target: MatusConfig
    }

    // One-time migration for legacy pre-PR sidecar (~/.config/matushell/gamemode-state.json).
    // Safely migrates stashed active state to MatusState and removes the obsolete file.
    FileView {
        id: legacyStateFile

        path: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/matushell/gamemode-state.json"
        blockLoading: true
        watchChanges: false
        onLoaded: {
            if (legacyAdapter.active && !MatusState.gamemodeActive) {
                MatusState.gamemodeActive = true
                MatusState.gamemodePrevDnd = legacyAdapter.prevDnd
                MatusState.gamemodePrevKeepAwake = legacyAdapter.prevKeepAwake
                MatusState.gamemodePrevCava = legacyAdapter.prevCava
                MatusState.gamemodePrevWallpaper = legacyAdapter.prevWallpaper
                if (MatusState.stateLoaded && MatusConfig.configLoaded)
                    root.restoreFromState()
            }
            Quickshell.execDetached(["rm", "-f", legacyStateFile.path])
        }

        JsonAdapter {
            id: legacyAdapter

            property bool active: false
            property bool prevDnd: false
            property bool prevKeepAwake: false
            property bool prevCava: true
            property bool prevWallpaper: true
        }
    }
}
