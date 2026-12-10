pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Services

// Live Hyprland window-state for shell surfaces. Consumed by reservation
// hiding, shell reveal gating, dock/bar/background widgets.
Singleton {
    id: root

    // --- Public API ---

    // True when the focused monitor (or any monitor) has windows on its visible workspace
    readonly property bool hasVisibleWindows: {
        const mon = Hyprland.focusedMonitor || (Hyprland.monitors.values.length > 0 ? Hyprland.monitors.values[0] : null)
        return monitorHasWindows(mon)
    }

    // --- Functions ---

    // True when any toplevel exists on this monitor's visible workspace
    function monitorHasWindows(monitor) {
        if (!monitor)
            return false

        const sp = monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null
        const visibleSpecialName = (sp && sp.name) ? sp.name : ""

        return Hyprland.workspaces.values.some(function (workspace) {
            if (!workspace.monitor || workspace.monitor.name !== monitor.name)
                return false

            const isVisible = workspace.active || (visibleSpecialName !== "" && workspace.name === visibleSpecialName)
            if (!isVisible)
                return false

            return workspace.toplevels.values.length > 0
        })
    }

    // Shared frost gate: config loaded, windowBlur enabled, windows on the monitor's workspace, nothing covering the desktop.
    // compositor=true selects the walld-delegated path (compositor-side scrim); false the shell-rendered path (in-shell shader).
    function windowBlurActive(monitor, fullscreen, compositor = false) {
        if (!MatusConfig.configLoaded || MatusWallpaperService.walldRendering !== compositor)
            return false
        return MatusConfig.wallpaper.windowBlur.enabled && monitorHasWindows(monitor) && !fullscreen && !MatusLockService.locked
    }

    // True when any toplevel on this monitor's visible workspace is true
    function isMonitorFullscreen(monitor) {
        if (!monitor)
            return false

        const sp = monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null
        const visibleSpecialName = (sp && sp.name) ? sp.name : ""

        return Hyprland.workspaces.values.some(function (workspace) {
            if (!workspace.monitor || workspace.monitor.name !== monitor.name)
                return false

            const isVisible = workspace.active || (visibleSpecialName !== "" && workspace.name === visibleSpecialName)
            if (!isVisible)
                return false

            return workspace.toplevels.values.some(function (toplevel) {
                if (!toplevel)
                    return false

                // Hyprland fullscreen enum: 0 none, 1 maximized, 2 fullscreen
                // Only mode 2 true fullscreen hides.
                const isWaylandFs = Boolean(toplevel.wayland && toplevel.wayland.fullscreen)
                const fs = toplevel.lastIpcObject ? toplevel.lastIpcObject.fullscreen : 0
                const isIpcFs = fs === true || fs === 2

                return isWaylandFs || isIpcFs
            })
        })
    }

    // Keeps lastIpcObject.specialWorkspace fresh for isMonitorFullscreen.
    Connections {
        function onRawEvent(event) {
            switch (event.name) {
            case "activespecial":
            case "activespecialv2":
                specialWsRefresh.schedule()
                break
            case "fullscreen":
            case "fullscreenstate":
            case "minimize":
            case "changefloatingmode":
            case "pin":
            case "openwindow":
            case "closewindow":
            case "movewindow":
                toplevelsRefresh.schedule()
                break
            }
        }

        target: Hyprland
    }

    // make sure to always keep special workspaces up to date
    MatusDebounce {
        id: specialWsRefresh

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors()
            Hyprland.refreshWorkspaces()
        }
    }

    // make sure to always keep toplevels up to date
    MatusDebounce {
        id: toplevelsRefresh

        interval: 150
        onTriggered: Hyprland.refreshToplevels()
    }
}
