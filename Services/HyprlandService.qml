pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property var workspaces: {
        const allWs = Hyprland.workspaces?.values || []
        return allWs.filter(ws => ws.id > -1).slice().sort((a, b) => a.id - b.id)
    }

    readonly property var monitors: Hyprland.monitors?.values || []
    readonly property var focusedWorkspace: Hyprland.focusedWorkspace
    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property var toplevels: Hyprland.toplevels?.values || []

    function workspacesForMonitor(monitorName) {
        if (!monitorName) return root.workspaces
        const monitorWs = root.workspaces.filter(ws => ws.monitor?.name === monitorName)
        return monitorWs.length > 0 ? monitorWs : root.workspaces
    }

    function activeWorkspaceIdForMonitor(monitorName) {
        if (!monitorName) return Hyprland.focusedWorkspace?.id ?? 1
        const monitor = Hyprland.monitors?.values?.find(m => m.name === monitorName)
        return monitor?.activeWorkspace?.id ?? Hyprland.focusedWorkspace?.id ?? 1
    }

    function switchWorkspace(monitorName, direction) {
        const ws = workspacesForMonitor(monitorName)
        if (ws.length < 2) return

        const activeId = activeWorkspaceIdForMonitor(monitorName)
        const currentIdx = ws.findIndex(w => w.id === activeId)
        const validIdx = currentIdx === -1 ? 0 : currentIdx
        const nextIdx = direction > 0
            ? Math.min(validIdx + 1, ws.length - 1)
            : Math.max(validIdx - 1, 0)

        if (nextIdx !== validIdx)
            ws[nextIdx].activate()
    }

    function dispatch(request) {
        Hyprland.dispatch(request)
    }

    function refreshMonitors() { Hyprland.refreshMonitors() }
    function refreshWorkspaces() { Hyprland.refreshWorkspaces() }
    function refreshToplevels() { Hyprland.refreshToplevels() }
}
