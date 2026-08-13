pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Overlays

Item {
    id: root

    // --- Host-provided context ---
    property var panelScreen: null
    property bool hovered: false

    // --- State exposed to host ---
    // When the visualizer is active and auto-hide-dock is on, treat the dock as
    // unpinned — hover-reveal only, no space reservation — so the mountain wave
    // is visible at the bottom of the screen.
    readonly property bool _visHideDock: MatusConfig.visualizerEnabled && MatusConfig.visualizerAutoHideDock
    readonly property bool isActive: MatusConfig.dockEnabled && MatusTaskbarService.apps.length > 0 && !fullscreenActive && ((MatusConfig.dockPinned && !_visHideDock) || root.hovered || (!hasWindows && !_visHideDock))
    readonly property int desiredWidth: Math.max(Theming.dockMinWidth, dockRow.implicitWidth + Theming.spacingLg * 2)
    readonly property int desiredHeight: Theming.dockHeight
    readonly property int exclusiveZoneHeight: (MatusConfig.dockEnabled && MatusConfig.dockPinned && !_visHideDock && !fullscreenActive) ? Theming.dockHeight : 0

    // --- Workspace state ---
    readonly property var currentMonitor: Hyprland.monitorFor(root.panelScreen)
    readonly property string visibleSpecialWorkspaceName: {
        if (!currentMonitor || !currentMonitor.lastIpcObject)
            return "";
        let sp = currentMonitor.lastIpcObject.specialWorkspace;
        return (sp && sp.name) ? sp.name : "";
    }
    readonly property var specialWorkspace: {
        if (visibleSpecialWorkspaceName === "")
            return null;
        let wsValues = Hyprland.workspaces.values;
        for (let i = 0; i < wsValues.length; i++) {
            if (wsValues[i].name === visibleSpecialWorkspaceName)
                return wsValues[i];
        }
        return null;
    }
    // Use the per-monitor active workspace (not Hyprland.focusedWorkspace which
    // is the globally focused workspace) so multi-monitor setups report the
    // correct window state for THIS monitor's dock.
    readonly property bool hasWindows: {
        if (specialWorkspace)
            return specialWorkspace.toplevels.values.length > 0;
        return (currentMonitor && currentMonitor.activeWorkspace) ? (currentMonitor.activeWorkspace.toplevels.values.length > 0) : false;
    }
    readonly property bool fullscreenActive: {
        if (specialWorkspace)
            return specialWorkspace.hasFullscreen;
        return (currentMonitor && currentMonitor.activeWorkspace) ? currentMonitor.activeWorkspace.hasFullscreen : false;
    }

    // --- Local State ---
    property string pendingUnpinAppId: ""

    // --- Dock content ---
    // Horizontal strip of app buttons — pinned apps, separator, then running apps.
    Row {
        id: dockRow

        anchors.centerIn: parent
        spacing: Theming.spacing

        // One DockAppButton per taskbar app entry (pinned + running).
        Repeater {
            model: MatusTaskbarService.apps

            delegate: DockAppButton {
                required property var modelData

                appToplevel: modelData

                onUnpinRequested: function (appId) {
                    root.pendingUnpinAppId = appId;
                    unpinPopup.show("Unpin App", "", "Are you sure you want to remove this app from the dock?", "Unpin");
                }
            }
        }
    }

    // Hyprland fires activespecial in bursts during workspace animations —
    // debounce to avoid redundant IPC refreshes.
    // Watches for special workspace visibility changes on this monitor.
    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                workspaceRefreshDebounce.schedule();
        }

        target: Hyprland
    }

    MatusDebounce {
        id: workspaceRefreshDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    // Destroy-on-close confirm popup for unpinning. pendingUnpinAppId lives on the
    // stable root (not the destroyable item) so it survives the popup being torn
    // down between confirms.
    MatusLazyConfirmPopup {
        id: unpinPopup

        barWindow: ({
                "screen": root.panelScreen
            })
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (root.pendingUnpinAppId !== "")
                MatusTaskbarService.togglePin(root.pendingUnpinAppId);
        }
    }
}
