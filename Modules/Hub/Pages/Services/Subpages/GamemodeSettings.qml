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

    MatusToggleRow {
        first: true
        last: true
        iconName: "sports_esports"
        title: "Game Mode Active"
        subtitle: MatusGamemodeService.active ? "Performance overrides and direct scanout active" : "Disabled"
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
        text: "Shell Overrides"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "notifications_paused"
        title: "Do Not Disturb"
        subtitle: MatusConfig.gamemodeDnd ? "Silence notification popups during Game Mode" : "Disabled"
        active: MatusConfig.gamemodeDnd
        checked: MatusConfig.gamemodeDnd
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
        onToggled: {
            MatusConfig.gamemodeWallpaperDisable = !MatusConfig.gamemodeWallpaperDisable;
            MatusLogger.log("Set", "Game Mode wallpaper disable " + (MatusConfig.gamemodeWallpaperDisable ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        id: shellFullscreenRow

        // Independent but Direct Scanout depends on it.
        // Notif on fullscreen overrides and force disable it.
        readonly property bool effective: !MatusConfig.notifFullscreenPopups && MatusConfig.gamemodeDisableShellOnFullscreen

        first: false
        last: true
        iconName: "fullscreen"
        title: "Disable Shell on Fullscreen"
        subtitle: {
            if (MatusConfig.notifFullscreenPopups)
                return MatusConfig.gamemodeDisableShellOnFullscreen ? "Overridden by Notifications on fullscreen — preference kept" : "Disabled";
            return MatusConfig.gamemodeDisableShellOnFullscreen ? "Hide the bar, dock, and popouts while a window is fullscreen" : "Disabled";
        }
        active: shellFullscreenRow.effective
        checked: shellFullscreenRow.effective
        enabled: !MatusConfig.notifFullscreenPopups
        onToggled: {
            MatusConfig.gamemodeDisableShellOnFullscreen = !MatusConfig.gamemodeDisableShellOnFullscreen;
            MatusLogger.log("Set", "Game Mode fullscreen shell disable " + (MatusConfig.gamemodeDisableShellOnFullscreen ? "enabled" : "disabled"));
        }
    }

    // Hyprland Performance Overrides Section
    HubSectionHeader {
        first: false
        text: "Hyprland Performance Overrides"
    }

    MatusToggleRow {
        id: scanoutRow

        // Needs hardware cursor and shell disable on fullscreen to be enabled
        // Notif on fullscreen overrides and force disable it.
        readonly property bool effective: !MatusConfig.notifFullscreenPopups && MatusConfig.gamemodeHyprDirectScanout

        first: true
        last: false
        iconName: "desktop_windows"
        title: "Direct Scanout"
        subtitle: {
            if (MatusConfig.notifFullscreenPopups)
                return MatusConfig.gamemodeHyprDirectScanout ? "Overridden by Notifications on fullscreen — preference kept" : "Disabled";
            var missing = [];
            if (!MatusConfig.gamemodeHyprHwCursor)
                missing.push("Hardware Cursor");
            if (!MatusConfig.gamemodeDisableShellOnFullscreen)
                missing.push("Disable Shell on Fullscreen");
            if (missing.length > 0)
                return "Requires " + missing.join(" and ") + " — enable " + (missing.length > 1 ? "them" : "it") + " first";
            return MatusConfig.gamemodeHyprDirectScanout ? "Bypass compositor to scan out fullscreen buffers directly" : "Disabled";
        }
        active: scanoutRow.effective
        checked: scanoutRow.effective
        enabled: MatusConfig.gamemodeHyprHwCursor && MatusConfig.gamemodeDisableShellOnFullscreen && !MatusConfig.notifFullscreenPopups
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
        onToggled: {
            MatusConfig.gamemodeHyprTearing = !MatusConfig.gamemodeHyprTearing;
            MatusLogger.log("Set", "Game Mode Hyprland tearing " + (MatusConfig.gamemodeHyprTearing ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "motion_photos_off"
        title: "Disable Animations"
        subtitle: MatusConfig.gamemodeHyprAnimations ? "Turn off Hyprland window and layer animations" : "Disabled"
        active: MatusConfig.gamemodeHyprAnimations
        checked: MatusConfig.gamemodeHyprAnimations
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
        onToggled: {
            MatusConfig.gamemodeHyprBlur = !MatusConfig.gamemodeHyprBlur;
            MatusLogger.log("Set", "Game Mode Hyprland blur " + (MatusConfig.gamemodeHyprBlur ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "hide"
        title: "Disable Shadows"
        subtitle: MatusConfig.gamemodeHyprShadows ? "Turn off drop shadows on windows" : "Disabled"
        active: MatusConfig.gamemodeHyprShadows
        checked: MatusConfig.gamemodeHyprShadows
        onToggled: {
            MatusConfig.gamemodeHyprShadows = !MatusConfig.gamemodeHyprShadows;
            MatusLogger.log("Set", "Game Mode Hyprland shadows " + (MatusConfig.gamemodeHyprShadows ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "opacity"
        title: "Force Opaque Windows"
        subtitle: MatusConfig.gamemodeHyprOpaque ? "Disable window transparency for full opacity rendering" : "Disabled"
        active: MatusConfig.gamemodeHyprOpaque
        checked: MatusConfig.gamemodeHyprOpaque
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
        onToggled: {
            MatusConfig.gamemodeHyprGapsRounding = !MatusConfig.gamemodeHyprGapsRounding;
            MatusLogger.log("Set", "Game Mode Hyprland gaps & rounding " + (MatusConfig.gamemodeHyprGapsRounding ? "enabled" : "disabled"));
        }
    }
}
