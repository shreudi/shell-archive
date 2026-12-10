import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Modules.AreaPicker.ScreenRecorder
import qs.Modules.AreaPicker.ScreenSnip

// Global shortcuts for everything in the unified shell:
// - bar
// - bar widgets
// - drawers
Item {
    id: root

    // Suppress popouts and drawer shortcuts during edit mode or fullscreen Game Mode
    readonly property bool popoutsDisabled: {
        if (MatusEditMode.presented)
            return true
        if (!MatusState.disableShellOnFullscreen)
            return false
        const mon = Hyprland.focusedMonitor
        return MatusHyprlandState.isMonitorFullscreen(mon)
    }

    property bool launcherInterrupted: false

    // Drawer shortcuts route through the drawers host once it has registered.
    function toggleDrawers(fn) {
        if (popoutsDisabled)
            return
        var drawers = MatusOverlays.drawersContent
        if (drawers)
            fn(drawers)
    }

    // -- Bar widget shortcuts --
    GlobalShortcut {
        appid: "matushell"
        name: "themeToggle"
        description: "Toggle light/dark theme"
        onPressed: Theming.toggleTheme()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "wallpaperPicker"
        description: "Toggle wallpaper picker"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleWallpaperPicker()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "notificationPanel"
        description: "Toggle notification panel"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleNotifPanel()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleControlCenter()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "editModeToggle"
        description: "Toggle background widget edit mode"
        onPressed: {
            if (MatusEditMode.active || MatusEditMode._openPending)
                MatusEditMode.closeEditMode()
            else if (!MatusLockService.locked && !MatusLockService.lockPending && !MatusPolkitService.isActive)
                MatusEditMode.openEditMode("")
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "powerMenu"
        description: "Toggle power menu"
        onPressed: if (!MatusEditMode.presented)
            MatusOverlays.togglePowerMenu()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "mediaPlayer"
        description: "Toggle media player"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleMediaPlayer(null)
    }

    GlobalShortcut {
        appid: "matushell"
        name: "systemMonitor"
        description: "Toggle system monitor popout"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleSystemMonitor()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "overview"
        description: "Toggle workspace overview"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleOverview()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "colorPicker"
        description: "Pick a screen color"
        onPressed: MatusOverlays.pickColor()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "screenshotRegion"
        description: "Open the screen snipper (region mode)"
        onPressed: MatusOverlays.snipRequested(ScreenSnip.Mode.Region)
    }

    GlobalShortcut {
        appid: "matushell"
        name: "screenshotFullscreen"
        description: "Open the screen snipper (fullscreen mode)"
        onPressed: MatusOverlays.snipRequested(ScreenSnip.Mode.Fullscreen)
    }

    GlobalShortcut {
        appid: "matushell"
        name: "screenshotFullscreenNow"
        description: "Take an immediate fullscreen screenshot"
        onPressed: MatusOverlays.snipRequested(ScreenSnip.Mode.FullscreenNow)
    }

    GlobalShortcut {
        appid: "matushell"
        name: "recordRegion"
        description: "Open the screen recorder (region mode)"
        onPressed: MatusOverlays.recordRequested(ScreenRecorder.Mode.Region)
    }

    GlobalShortcut {
        appid: "matushell"
        name: "recordFullscreen"
        description: "Open the screen recorder (fullscreen mode)"
        onPressed: MatusOverlays.recordRequested(ScreenRecorder.Mode.Fullscreen)
    }

    GlobalShortcut {
        appid: "matushell"
        name: "recordFullscreenNow"
        description: "Start or stop immediate fullscreen recording"
        onPressed: MatusOverlays.recordFullscreenNow()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "hub"
        description: "Toggle settings hub"
        onPressed: if (!popoutsDisabled)
            MatusOverlays.toggleHub()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "toggleGamemode"
        description: "Toggle Game Mode"
        onPressed: MatusGamemodeService.toggle()
    }

    // -- Drawer widget shortcuts --
    GlobalShortcut {
        appid: "matushell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: root.launcherInterrupted = false
        onReleased: {
            if (!root.launcherInterrupted && !root.popoutsDisabled)
                toggleDrawers(drawers => drawers.toggleLauncher())
            root.launcherInterrupted = false
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "launcherInterrupt"
        description: "Interrupt launcher keybind"
        onPressed: root.launcherInterrupted = true
    }

    GlobalShortcut {
        appid: "matushell"
        name: "clipboard"
        description: "Toggle clipboard manager"
        onPressed: toggleDrawers(drawers => drawers.toggleCommand("clipboard"))
    }

    GlobalShortcut {
        appid: "matushell"
        name: "calculator"
        description: "Toggle calculator"
        onPressed: toggleDrawers(drawers => drawers.toggleCommand("calculator"))
    }

    GlobalShortcut {
        appid: "matushell"
        name: "emoji"
        description: "Toggle emoji picker"
        onPressed: toggleDrawers(drawers => drawers.toggleCommand("emoji"))
    }

    GlobalShortcut {
        appid: "matushell"
        name: "wallpaperCarousel"
        description: "Toggle wallpaper carousel"
        onPressed: toggleDrawers(drawers => drawers.toggleCommand("wallpaper"))
    }
}
