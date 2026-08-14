import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services

// Global shortcuts for the whole shell (appid "matushell"). Each shortcut
// emits a MatusOverlays toggle signal or reaches the drawers host — same
// path as the corresponding bar widget click. Caelestia-equivalent:
// Shortcuts.qml.
Item {
    id: root

    // --- Bar Widgets Shortcuts ---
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
        name: "notificationPanel"
        description: "Toggle notification panel"
        onPressed: MatusOverlays.toggleNotifPanel()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: MatusOverlays.toggleControlCenter()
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

    GlobalShortcut {
        appid: "matushell"
        name: "toggleDnd"
        description: "Toggle Do Not Disturb"
        onPressed: MatusNotificationService.toggleDnd()
    }

    // --- Drawer Widgets Shortcuts ---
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

    // Misc Shortcuts
    GlobalShortcut {
        appid: "matushell"
        name: "toggleVisualizer"
        description: "Toggle background visualizer"
        onPressed: MatusConfig.visualizerEnabled = !MatusConfig.visualizerEnabled
    }
}
