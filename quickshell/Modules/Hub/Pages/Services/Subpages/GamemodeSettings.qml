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
        subtitle: MatusConfig.services.gamemode.dnd ? "Silence notification popups during Game Mode" : "Disabled"
        active: MatusConfig.services.gamemode.dnd
        checked: MatusConfig.services.gamemode.dnd
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.dnd = !MatusConfig.services.gamemode.dnd;
            MatusLogger.log("Set", "Game Mode DND " + (MatusConfig.services.gamemode.dnd ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "coffee"
        title: "Keep Awake"
        subtitle: MatusConfig.services.gamemode.keepAwake ? "Inhibit screen lock, sleep, and suspend during Game Mode" : "Disabled"
        active: MatusConfig.services.gamemode.keepAwake
        checked: MatusConfig.services.gamemode.keepAwake
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.keepAwake = !MatusConfig.services.gamemode.keepAwake;
            MatusLogger.log("Set", "Game Mode Keep Awake " + (MatusConfig.services.gamemode.keepAwake ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "graphic_eq"
        title: "Disable CAVA"
        subtitle: MatusConfig.services.gamemode.cavaDisable ? "Shut down visualisers and audio capture process to free CPU" : "Disabled"
        active: MatusConfig.services.gamemode.cavaDisable
        checked: MatusConfig.services.gamemode.cavaDisable
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.cavaDisable = !MatusConfig.services.gamemode.cavaDisable;
            MatusLogger.log("Set", "Game Mode CAVA disable " + (MatusConfig.services.gamemode.cavaDisable ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "wallpaper"
        title: "Disable Wallpaper"
        subtitle: MatusConfig.services.gamemode.wallpaperDisable ? "Unload wallpaper to free memory and GPU resources" : "Disabled"
        active: MatusConfig.services.gamemode.wallpaperDisable
        checked: MatusConfig.services.gamemode.wallpaperDisable
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.wallpaperDisable = !MatusConfig.services.gamemode.wallpaperDisable;
            MatusLogger.log("Set", "Game Mode wallpaper disable " + (MatusConfig.services.gamemode.wallpaperDisable ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "fullscreen"
        title: "Disable Shell on Fullscreen"
        // Independent — but Direct Scanout depends on it
        subtitle: MatusConfig.services.gamemode.disableShellOnFullscreen ? "Hide the bar, dock, and popouts while a window is fullscreen" : "Disabled"
        active: MatusConfig.services.gamemode.disableShellOnFullscreen
        checked: MatusConfig.services.gamemode.disableShellOnFullscreen
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.disableShellOnFullscreen = !MatusConfig.services.gamemode.disableShellOnFullscreen;
            MatusLogger.log("Set", "Game Mode fullscreen shell disable " + (MatusConfig.services.gamemode.disableShellOnFullscreen ? "enabled" : "disabled"));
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
            if (!MatusConfig.services.gamemode.hyprHwCursor)
                missing.push("Hardware Cursor");
            if (!MatusConfig.services.gamemode.disableShellOnFullscreen)
                missing.push("Disable Shell on Fullscreen");
            if (missing.length > 0)
                return "Requires " + missing.join(" and ") + " — enable " + (missing.length > 1 ? "them" : "it") + " first";
            return MatusConfig.services.gamemode.hyprDirectScanout ? "Bypass compositor to scan out fullscreen buffers directly" : "Disabled";
        }
        active: MatusConfig.services.gamemode.hyprDirectScanout
        checked: MatusConfig.services.gamemode.hyprDirectScanout
        enabled: !MatusGamemodeService.active && MatusConfig.services.gamemode.hyprHwCursor && MatusConfig.services.gamemode.disableShellOnFullscreen
        onToggled: {
            MatusConfig.services.gamemode.hyprDirectScanout = !MatusConfig.services.gamemode.hyprDirectScanout;
            MatusLogger.log("Set", "Game Mode Hyprland direct scanout " + (MatusConfig.services.gamemode.hyprDirectScanout ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "mouse"
        title: "Hardware Cursor"
        // Fully independent — only gates Direct Scanout when turned off
        subtitle: MatusConfig.services.gamemode.hyprHwCursor ? "Render the cursor on a hardware plane for lower latency" : "Disabled"
        active: MatusConfig.services.gamemode.hyprHwCursor
        checked: MatusConfig.services.gamemode.hyprHwCursor
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprHwCursor = !MatusConfig.services.gamemode.hyprHwCursor;
            MatusLogger.log("Set", "Game Mode Hyprland hardware cursor " + (MatusConfig.services.gamemode.hyprHwCursor ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "speed"
        title: "Allow Tearing"
        subtitle: MatusConfig.services.gamemode.hyprTearing ? "Enable asynchronous page flipping for lowest input latency" : "Disabled"
        active: MatusConfig.services.gamemode.hyprTearing
        checked: MatusConfig.services.gamemode.hyprTearing
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprTearing = !MatusConfig.services.gamemode.hyprTearing;
            MatusLogger.log("Set", "Game Mode Hyprland tearing " + (MatusConfig.services.gamemode.hyprTearing ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "animation"
        title: "Disable Animations"
        subtitle: MatusConfig.services.gamemode.hyprAnimations ? "Turn off Hyprland window and layer animations" : "Disabled"
        active: MatusConfig.services.gamemode.hyprAnimations
        checked: MatusConfig.services.gamemode.hyprAnimations
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprAnimations = !MatusConfig.services.gamemode.hyprAnimations;
            MatusLogger.log("Set", "Game Mode Hyprland animations " + (MatusConfig.services.gamemode.hyprAnimations ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "blur_off"
        title: "Disable Blur"
        subtitle: MatusConfig.services.gamemode.hyprBlur ? "Turn off Hyprland background and window blur" : "Disabled"
        active: MatusConfig.services.gamemode.hyprBlur
        checked: MatusConfig.services.gamemode.hyprBlur
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprBlur = !MatusConfig.services.gamemode.hyprBlur;
            MatusLogger.log("Set", "Game Mode Hyprland blur " + (MatusConfig.services.gamemode.hyprBlur ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "ev_shadow_minus"
        title: "Disable Shadows"
        subtitle: MatusConfig.services.gamemode.hyprShadows ? "Turn off drop shadows on windows" : "Disabled"
        active: MatusConfig.services.gamemode.hyprShadows
        checked: MatusConfig.services.gamemode.hyprShadows
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprShadows = !MatusConfig.services.gamemode.hyprShadows;
            MatusLogger.log("Set", "Game Mode Hyprland shadows " + (MatusConfig.services.gamemode.hyprShadows ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "shadow"
        title: "Force Opaque Windows"
        subtitle: MatusConfig.services.gamemode.hyprOpaque ? "Disable window transparency for full opacity rendering" : "Disabled"
        active: MatusConfig.services.gamemode.hyprOpaque
        checked: MatusConfig.services.gamemode.hyprOpaque
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprOpaque = !MatusConfig.services.gamemode.hyprOpaque;
            MatusLogger.log("Set", "Game Mode Hyprland opaque windows " + (MatusConfig.services.gamemode.hyprOpaque ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "crop_square"
        title: "Disable Gaps & Rounding"
        subtitle: MatusConfig.services.gamemode.hyprGapsRounding ? "Zero window rounding and workspace gaps" : "Disabled"
        active: MatusConfig.services.gamemode.hyprGapsRounding
        checked: MatusConfig.services.gamemode.hyprGapsRounding
        enabled: !MatusGamemodeService.active
        onToggled: {
            MatusConfig.services.gamemode.hyprGapsRounding = !MatusConfig.services.gamemode.hyprGapsRounding;
            MatusLogger.log("Set", "Game Mode Hyprland gaps & rounding " + (MatusConfig.services.gamemode.hyprGapsRounding ? "enabled" : "disabled"));
        }
    }
}
