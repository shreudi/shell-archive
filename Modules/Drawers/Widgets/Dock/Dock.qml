pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Shapes

// Dock widget: horizontal strip of pinned apps, a separator, then running apps
// for this monitor, with hover-reveal and pinned space reservation.
Item {
    id: root

    // --- Public API ---
    property var panelScreen: null
    property bool hovered: false
    // Whether the cursor is on the preview card itself (fed by DrawersContent).
    property bool previewCardHovered: false

    // --- State Exposed to Host ---
    readonly property bool isActive: MatusConfig.dockEnabled && MatusTaskbarService.apps.length > 0 && !fullscreenActive && ((MatusConfig.dockPinned && !visHideDock) || root.hovered || (!hasWindows && !visHideDock))
    readonly property int desiredWidth: Math.max(Theming.dockMinWidth, dockRow.implicitWidth + Theming.spacingLg * 2)
    readonly property int desiredHeight: Theming.dockHeight
    readonly property int exclusiveZoneHeight: (MatusConfig.dockEnabled && MatusConfig.dockPinned && !visHideDock && !fullscreenActive) ? Theming.dockHeight : 0

    // --- Local State ---
    // When the visualizer is active and auto-hide-dock is on, treat the dock as hover reveal only
    readonly property bool visHideDock: MatusConfig.visualizerEnabled && MatusConfig.visualizerAutoHideDock
    property string pendingUnpinAppId: ""

    // --- Preview State ---
    // Hover-sustain machine: a candidate must sit under the cursor for
    // previewDelay (600ms) to open the card; while the card is open, moving
    // across icons swaps instantly, and the card dies 150ms after neither
    // the icons nor the card are hovered.
    property var previewCandidate: null
    property var previewApp: null
    // Candidate icon center x, Dock-local (remapped by DrawersContent).
    property real previewAnchorX: 0

    // --- Workspace State ---
    // Use the per-monitor active workspace (not Hyprland.focusedWorkspace which
    // is the globally focused workspace) so multi-monitor setups report the
    // correct window state for THIS monitor's dock.
    readonly property var currentMonitor: Hyprland.monitorFor(root.panelScreen)
    readonly property string visibleSpecialWorkspaceName: {
        if (!currentMonitor || !currentMonitor.lastIpcObject)
            return "";
        const sp = currentMonitor.lastIpcObject.specialWorkspace;
        return (sp && sp.name) ? sp.name : "";
    }
    readonly property var specialWorkspace: {
        if (visibleSpecialWorkspaceName === "")
            return null;
        const wsValues = Hyprland.workspaces.values;
        for (let i = 0; i < wsValues.length; i++) {
            if (wsValues[i].name === visibleSpecialWorkspaceName)
                return wsValues[i];
        }
        return null;
    }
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

    signal launcherRequested

    // --- Functions ---
    function reportPreviewHover(entry, hovered) {
        if (!MatusConfig.dockPreviewEnabled)
            return;

        if (!hovered) {
            if (previewCandidate === entry)
                previewCandidate = null;
            return;
        }

        previewCandidate = entry;
        previewAnchorX = entry.mapToItem(root, entry.width / 2, 0).x;

        // Card already open: follow the cursor with no re-delay; pinned
        // (window-less) icons close the card instead of swapping.
        if (previewApp !== null) {
            previewApp = entry.appIsRunning ? entry.appToplevel : null;
        } else {
            // No card yet: (re)arm the dwell deadline for THIS candidate so
            // sweeping A→B mid-delay doesn't inherit A's original timer.
            previewDelayTimer.restart();
        }
    }

    // Dock fully unhovered (reveal dropped, e.g. fullscreen switch): drop the
    // candidate so the hide timer reaps the card instead of it surviving as
    // stale state until the next hover.
    onHoveredChanged: {
        if (!hovered)
            previewCandidate = null;
    }

    // Dock content — pin action, app buttons from the taskbar model
    // (pinned + running), then the launcher opener.
    RowLayout {
        id: dockRow

        anchors.centerIn: parent
        spacing: Theming.spacingMd

        MatusIconButton {
            id: pinButton

            visible: MatusConfig.dockShowPinButton
            iconName: "keep"
            iconColor: Theming.surfaceOn
            iconSize: Theming.iconSizeMd
            morphShape: MaterialShape.Shape.Pill
            active: MatusConfig.dockPinned
            Layout.alignment: Qt.AlignVCenter
            // topMargin = 2 * offset shifts a vCenter-aligned child down by offset,
            // matching the connected-mode glyph shift applied inside DockContent.
            Layout.topMargin: 2 * Theming.dockConnectedYOffset

            onClicked: {
                MatusConfig.dockPinned = !MatusConfig.dockPinned;
                MatusLogger.log("Dock", (MatusConfig.dockPinned ? "Pinned" : "Unpinned") + " dock");
            }
        }

        // Divider between the pin action and the app list.
        Rectangle {
            visible: pinButton.visible
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 2 * Theming.dockConnectedYOffset
            implicitWidth: 2
            implicitHeight: Theming.dockIconSize * 0.6
            color: Theming.withAlpha(Theming.surfaceOn, 0.15)
        }

        Repeater {
            model: MatusTaskbarService.apps

            delegate: DockContent {
                id: appEntry

                required property var modelData

                Layout.alignment: Qt.AlignVCenter
                appToplevel: modelData

                // App quit while it was the preview candidate/target: drop
                // the stale references so timer bindings stop dereferencing
                // a destroyed delegate/toplevel.
                Component.onDestruction: {
                    if (root.previewCandidate === appEntry)
                        root.previewCandidate = null;
                    if (root.previewApp === appEntry.appToplevel)
                        root.previewApp = null;
                }

                onUnpinRequested: function (appId) {
                    root.pendingUnpinAppId = appId;
                    unpinPopup.show("Unpin App", "", "Are you sure you want to remove this app from the dock?", "Unpin");
                }

                onPreviewHoverChanged: function (hovered) {
                    root.reportPreviewHover(appEntry, hovered);
                }
            }
        }

        // Divider between the app list and the launcher opener.
        Rectangle {
            visible: launcherButton.visible
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 2 * Theming.dockConnectedYOffset
            implicitWidth: 2
            implicitHeight: Theming.dockIconSize * 0.6
            color: Theming.withAlpha(Theming.surfaceOn, 0.15)
        }

        MatusIconButton {
            id: launcherButton

            visible: MatusConfig.dockShowLauncherButton
            iconName: "apps"
            iconColor: Theming.surfaceOn
            iconSize: Theming.iconSizeMd
            restShape: MaterialShape.Shape.Square
            morphShape: MaterialShape.Shape.Slanted
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 2 * Theming.dockConnectedYOffset

            onClicked: root.launcherRequested()
        }
    }

    // Hyprland fires activespecial in bursts during workspace animations
    // debounce to avoid redundant IPC refreshes.
    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                workspaceRefreshDebounce.schedule();
        }

        target: Hyprland
    }

    // Preview feature toggled off in the Hub: tear down open state so the
    // card doesn't linger until the next hover cycle.
    Connections {
        function onDockPreviewEnabledChanged() {
            if (!MatusConfig.dockPreviewEnabled) {
                root.previewCandidate = null;
                root.previewApp = null;
            }
        }

        target: MatusConfig
    }

    MatusDebounce {
        id: workspaceRefreshDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    // Both timers derive `running` from the preview state so state flips
    // cancel them declaratively; the dwell deadline itself is re-armed per
    // candidate in reportPreviewHover.
    Timer {
        id: previewDelayTimer

        interval: 600
        running: root.previewCandidate !== null && root.previewCandidate.appIsRunning && root.previewApp === null
        onTriggered: root.previewApp = root.previewCandidate.appToplevel
    }

    Timer {
        id: previewHideTimer

        interval: 150
        running: root.previewApp !== null && root.previewCandidate === null && !root.previewCardHovered
        onTriggered: root.previewApp = null
    }

    // Destroy-on-close confirm popup for unpinning.
    // pendingUnpinAppId lives on the down between confirms.
    MatusConfirmPopup {
        id: unpinPopup

        bar: ({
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
