import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services

Item {
    id: root

    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: MatusOverlays.toggleSettings()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "notifications"
        description: "Toggle notification panel"
        onPressed: MatusOverlays.toggleNotifications()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: MatusOverlays.toggleControlCenter()
    }

    // wrap under a loader because if theme generation is set to "custom" this shortcut wont exist as theme toggle widget is not laoded.
    Loader {
        active: !MatusConfig.useCustomGenerator
        sourceComponent: GlobalShortcut {
            appid: "matushell"
            name: "themeToggle"
            description: "Toggle light/dark theme"
            onPressed: Theming.toggleTheme()
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "toggleDnd"
        description: "Toggle Do Not Disturb"
        onPressed: MatusNotificationService.toggleDnd()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "toggleVisualizer"
        description: "Toggle background visualizer"
        onPressed: MatusConfig.visualizerEnabled = !MatusConfig.visualizerEnabled
    }

    GlobalShortcut {
        appid: "matushell"
        name: "powerMenu"
        description: "Toggle power menu"
        onPressed: MatusOverlays.togglePowerMenu()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "mediaPlayer"
        description: "Toggle media player"
        onPressed: MatusOverlays.toggleMediaPlayer()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "colorPicker"
        description: "Pick a screen color with hyprpicker"
        onPressed: MatusOverlays.pickColor()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "hub"
        description: "Toggle settings hub"
        onPressed: MatusOverlays.toggleHub()
    }

    // wrap under a loader because if wallpaper manager is disabled this shortcut wont exist.
    Loader {
        active: MatusConfig.wallpaperEnabled
        sourceComponent: GlobalShortcut {
            appid: "matushell"
            name: "wallpaperPicker"
            description: "Toggle wallpaper picker"
            onPressed: MatusOverlays.toggleWallpaperPicker()
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: {
            var drawers = MatusOverlays.drawersContent;
            if (drawers)
                drawers.toggleLauncher();
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "clipboard"
        description: "Toggle clipboard manager"
        onPressed: {
            var drawers = MatusOverlays.drawersContent;
            if (drawers)
                drawers.toggleClipboard();
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "calculator"
        description: "Toggle calculator"
        onPressed: {
            var drawers = MatusOverlays.drawersContent;
            if (drawers)
                drawers.toggleCalculator();
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "emoji"
        description: "Toggle emoji picker"
        onPressed: {
            var drawers = MatusOverlays.drawersContent;
            if (drawers)
                drawers.toggleEmoji();
        }
    }
}
