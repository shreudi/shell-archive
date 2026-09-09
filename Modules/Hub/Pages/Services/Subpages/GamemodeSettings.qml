pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Game Mode Settings"
    isSubPage: true

    // Master Status
    HubSectionHeader {
        first: true
        text: "Status"
    }

    // Note: Preferences only apply on the next Game Mode run, so they are locked while active
    MatusToggleRow {
        first: true
        last: true
        iconName: "sports_esports"
        title: "Game Mode Active"
        subtitle: MatusGamemodeService.active ? "Active (turn off Game Mode to edit preferences below)" : "Disabled"
        active: MatusGamemodeService.active
        checked: MatusGamemodeService.active
        onToggled: {
            MatusGamemodeService.toggle();
            MatusLogger.log("Set", "Game Mode " + (MatusGamemodeService.active ? "enabled" : "disabled"));
        }
    }

    // Shell Overrides Section
    HubSectionHeader {
        first: false
        text: MatusGamemodeService.active ? "Shell Overrides (Locked)" : "Shell Overrides"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "notifications_paused"
        title: "Do Not Disturb"
        subtitle: MatusConfig.gamemodeDnd ? "Silence notification popups during Game Mode" : "Disabled"
        active: MatusConfig.gamemodeDnd
        checked: MatusConfig.gamemodeDnd
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeDnd = !MatusConfig.gamemodeDnd;
            MatusLogger.log("Set", "Game Mode DND " + (MatusConfig.gamemodeDnd ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "coffee"
        title: "Keep Awake"
        subtitle: MatusConfig.gamemodeKeepAwake ? "Inhibit screen lock, sleep, and suspend during Game Mode" : "Disabled"
        active: MatusConfig.gamemodeKeepAwake
        checked: MatusConfig.gamemodeKeepAwake
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeKeepAwake = !MatusConfig.gamemodeKeepAwake;
            MatusLogger.log("Set", "Game Mode Keep Awake " + (MatusConfig.gamemodeKeepAwake ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "graphic_eq"
        title: "Disable CAVA"
        subtitle: MatusConfig.gamemodeCavaDisable ? "Shut down visualizers and audio capture process to free CPU" : "Disabled"
        active: MatusConfig.gamemodeCavaDisable
        checked: MatusConfig.gamemodeCavaDisable
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeCavaDisable = !MatusConfig.gamemodeCavaDisable;
            MatusLogger.log("Set", "Game Mode CAVA disable " + (MatusConfig.gamemodeCavaDisable ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "wallpaper"
        title: "Disable Wallpaper"
        subtitle: MatusConfig.gamemodeWallpaperDisable ? "Unload wallpaper to free memory and GPU resources" : "Disabled"
        active: MatusConfig.gamemodeWallpaperDisable
        checked: MatusConfig.gamemodeWallpaperDisable
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeWallpaperDisable = !MatusConfig.gamemodeWallpaperDisable;
            MatusLogger.log("Set", "Game Mode wallpaper disable " + (MatusConfig.gamemodeWallpaperDisable ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "fullscreen"
        title: "Disable Shell on Fullscreen"
        // Independent — but Direct Scanout depends on it
        subtitle: MatusConfig.gamemodeDisableShellOnFullscreen ? "Hide the bar, dock, and popouts while a window is fullscreen" : "Disabled"
        active: MatusConfig.gamemodeDisableShellOnFullscreen
        checked: MatusConfig.gamemodeDisableShellOnFullscreen
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeDisableShellOnFullscreen = !MatusConfig.gamemodeDisableShellOnFullscreen;
            MatusLogger.log("Set", "Game Mode fullscreen shell disable " + (MatusConfig.gamemodeDisableShellOnFullscreen ? "enabled" : "disabled"));
        }
    }

    // Hyprland Performance Overrides Section
    HubSectionHeader {
        first: false
        text: MatusGamemodeService.active ? "Hyprland Performance Overrides (Locked)" : "Hyprland Performance Overrides"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "desktop_windows"
        title: "Direct Scanout"
        // Gated: needs both dependencies on
        subtitle: {
            var missing = [];
            if (!MatusConfig.gamemodeHyprHwCursor)
                missing.push("Hardware Cursor");
            if (!MatusConfig.gamemodeDisableShellOnFullscreen)
                missing.push("Disable Shell on Fullscreen");
            if (missing.length > 0)
                return "Requires " + missing.join(" and ") + " — enable " + (missing.length > 1 ? "them" : "it") + " first";
            return MatusConfig.gamemodeHyprDirectScanout ? "Bypass compositor to scan out fullscreen buffers directly" : "Disabled";
        }
        active: MatusConfig.gamemodeHyprDirectScanout
        checked: MatusConfig.gamemodeHyprDirectScanout
        enabled: !MatusGamemodeService.active && MatusConfig.gamemodeHyprHwCursor && MatusConfig.gamemodeDisableShellOnFullscreen
        onToggled: {
            MatusConfig.gamemodeHyprDirectScanout = !MatusConfig.gamemodeHyprDirectScanout;
            MatusLogger.log("Set", "Game Mode Hyprland direct scanout " + (MatusConfig.gamemodeHyprDirectScanout ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "mouse"
        title: "Hardware Cursor"
        // Fully independent — only gates Direct Scanout when turned off
        subtitle: MatusConfig.gamemodeHyprHwCursor ? "Render the cursor on a hardware plane for lower latency" : "Disabled"
        active: MatusConfig.gamemodeHyprHwCursor
        checked: MatusConfig.gamemodeHyprHwCursor
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprHwCursor = !MatusConfig.gamemodeHyprHwCursor;
            MatusLogger.log("Set", "Game Mode Hyprland hardware cursor " + (MatusConfig.gamemodeHyprHwCursor ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "speed"
        title: "Allow Tearing"
        subtitle: MatusConfig.gamemodeHyprTearing ? "Enable asynchronous page flipping for lowest input latency" : "Disabled"
        active: MatusConfig.gamemodeHyprTearing
        checked: MatusConfig.gamemodeHyprTearing
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprTearing = !MatusConfig.gamemodeHyprTearing;
            MatusLogger.log("Set", "Game Mode Hyprland tearing " + (MatusConfig.gamemodeHyprTearing ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "animation"
        title: "Disable Animations"
        subtitle: MatusConfig.gamemodeHyprAnimations ? "Turn off Hyprland window and layer animations" : "Disabled"
        active: MatusConfig.gamemodeHyprAnimations
        checked: MatusConfig.gamemodeHyprAnimations
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprAnimations = !MatusConfig.gamemodeHyprAnimations;
            MatusLogger.log("Set", "Game Mode Hyprland animations " + (MatusConfig.gamemodeHyprAnimations ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "blur_off"
        title: "Disable Blur"
        subtitle: MatusConfig.gamemodeHyprBlur ? "Turn off Hyprland background and window blur" : "Disabled"
        active: MatusConfig.gamemodeHyprBlur
        checked: MatusConfig.gamemodeHyprBlur
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprBlur = !MatusConfig.gamemodeHyprBlur;
            MatusLogger.log("Set", "Game Mode Hyprland blur " + (MatusConfig.gamemodeHyprBlur ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "ev_shadow_minus"
        title: "Disable Shadows"
        subtitle: MatusConfig.gamemodeHyprShadows ? "Turn off drop shadows on windows" : "Disabled"
        active: MatusConfig.gamemodeHyprShadows
        checked: MatusConfig.gamemodeHyprShadows
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprShadows = !MatusConfig.gamemodeHyprShadows;
            MatusLogger.log("Set", "Game Mode Hyprland shadows " + (MatusConfig.gamemodeHyprShadows ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "shadow"
        title: "Force Opaque Windows"
        subtitle: MatusConfig.gamemodeHyprOpaque ? "Disable window transparency for full opacity rendering" : "Disabled"
        active: MatusConfig.gamemodeHyprOpaque
        checked: MatusConfig.gamemodeHyprOpaque
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprOpaque = !MatusConfig.gamemodeHyprOpaque;
            MatusLogger.log("Set", "Game Mode Hyprland opaque windows " + (MatusConfig.gamemodeHyprOpaque ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "crop_square"
        title: "Disable Gaps & Rounding"
        subtitle: MatusConfig.gamemodeHyprGapsRounding ? "Zero window rounding and workspace gaps" : "Disabled"
        active: MatusConfig.gamemodeHyprGapsRounding
        checked: MatusConfig.gamemodeHyprGapsRounding
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.gamemodeHyprGapsRounding = !MatusConfig.gamemodeHyprGapsRounding;
            MatusLogger.log("Set", "Game Mode Hyprland gaps & rounding " + (MatusConfig.gamemodeHyprGapsRounding ? "enabled" : "disabled"));
        }
    }
}
