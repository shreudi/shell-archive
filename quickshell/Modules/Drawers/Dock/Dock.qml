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
    property bool previewCardHovered: false

    // --- State Exposed to Host ---
    readonly property bool dockAtTop: MatusConfig.bar.position === "bottom"
    readonly property bool isActive: {
        if (MatusEditMode.active)
            return MatusEditMode.showDock && MatusConfig.dock.enabled && MatusTaskbarService.apps.length > 0
        return MatusConfig.dock.enabled && MatusTaskbarService.apps.length > 0 && !fullscreenActive && ((MatusConfig.dock.pinned && !visHideDock) || root.hovered || (!hasWindows && !visHideDock))
    }
    readonly property int desiredWidth: Math.max(Theming.dockMinWidth, dockRow.implicitWidth + Theming.spacingLg * 2)
    readonly property int desiredHeight: Theming.dockHeight
    readonly property int exclusiveZoneHeight: (MatusConfig.dock.enabled && MatusConfig.dock.pinned && !visHideDock && !fullscreenActive) ? Theming.dockHeight : 0

    // --- Local State ---
    // When the visualiser is active and auto-hide-dock is on, treat the dock as hover reveal only
    readonly property bool visHideDock: MatusConfig.visualiser.enabled && MatusConfig.visualiser.autoHideDock && MatusCavaService.active
    property string pendingUnpinAppId: ""

    // --- Preview State ---
    // Hover-sustain machine: a candidate must sit under the cursor for
    // previewDelay (600ms) to open the card; while the card is open, moving
    // across icons swaps instantly, and the card dies 150ms after neither
    // the icons nor the card are hovered.
    property var previewCandidate: null
    property var previewApp: null
    property real previewAnchorX: 0

    // --- Workspace State ---
    // Use the per-monitor active workspace (not Hyprland.focusedWorkspace which
    // is the globally focused workspace) so multi-monitor setups report the
    // correct window state for THIS monitor's dock.
    readonly property var currentMonitor: Hyprland.monitorFor(root.panelScreen)
    readonly property string visibleSpecialWorkspaceName: {
        if (!currentMonitor || !currentMonitor.lastIpcObject)
            return ""
        const sp = currentMonitor.lastIpcObject.specialWorkspace
        return (sp && sp.name) ? sp.name : ""
    }

    // Special workspace handling
    // Make sure to hide dock when a special workspace is active, even if it has no windows
    readonly property var specialWorkspace: {
        if (visibleSpecialWorkspaceName === "")
            return null
        const wsValues = Hyprland.workspaces.values
        for (let i = 0; i < wsValues.length; i++) {
            if (wsValues[i].name === visibleSpecialWorkspaceName)
                return wsValues[i]
        }
        return null
    }
    readonly property bool hasWindows: {
        if (specialWorkspace)
            return specialWorkspace.toplevels.values.length > 0
        return (currentMonitor && currentMonitor.activeWorkspace) ? (currentMonitor.activeWorkspace.toplevels.values.length > 0) : false
    }
    readonly property bool fullscreenActive: MatusHyprlandState.isMonitorFullscreen(currentMonitor)

    signal launcherRequested

    // --- Functions ---
    function reportPreviewHover(entry, hovered) {
        if (!MatusConfig.dock.previewEnabled)
            return
        if (!hovered) {
            if (previewCandidate === entry)
                previewCandidate = null
            return
        }

        previewCandidate = entry
        previewAnchorX = entry.mapToItem(root, entry.width / 2, 0).x

        // Card already open: follow the cursor with no re-delay; pinned
        // (window-less) icons close the card instead of swapping.
        if (previewApp !== null) {
            previewApp = entry.appIsRunning ? entry.appToplevel : null
        } else {
            // No card yet: (re)arm the dwell deadline for THIS candidate so
            // sweeping A→B mid-delay doesn't inherit A's original timer.
            // Window-less (pinned, not running) candidates have nothing to
            // preview — never arm the timer for them.
            if (entry.appIsRunning)
                previewDelayTimer.restart()
        }
    }

    // When no candidate is hovered anymore, drop all preview state
    onHoveredChanged: {
        if (!hovered)
            previewCandidate = null
    }

    // Dock content
    RowLayout {
        id: dockRow

        anchors.centerIn: parent
        spacing: Theming.dockIconSpacing

        MatusIconButton {
            id: pinButton

            visible: MatusConfig.dock.showPinButton
            iconName: "keep"
            // Material style: primaryContainer chip, primary on hover and
            // while pinned; icon follows the bg on-color.
            iconColor: {
                if (!Theming.dockMaterial)
                    return Theming.surfaceOn
                if (MatusConfig.dock.pinned)
                    return Theming.primaryOn
                return pinButton.hovered ? Theming.primaryOn : Theming.primaryContainerOn
            }
            bgColor: Theming.dockMaterial ? (MatusConfig.dock.pinned ? Theming.primary : Theming.primaryContainer) : null
            hoverColor: Theming.dockMaterial ? Theming.primary : null
            iconSize: Theming.dockMaterial ? Theming.iconSizeLg : Theming.iconSizeMd
            restShape: Theming.dockMaterial ? MaterialShape.Shape.Cookie6Sided : MaterialShape.Shape.Circle
            morphShape: Theming.dockMaterial ? MaterialShape.Shape.VerySunny : MaterialShape.Shape.Pill
            engage: MatusIconButton.Engage.Leap
            buttonSize: Theming.dockMaterial ? Theming.dockContainerSize : Theming.iconCircleSize
            active: MatusConfig.dock.pinned
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset // in connected mode shift towards frame

            onClicked: {
                MatusConfig.dock.pinned = !MatusConfig.dock.pinned
                MatusLogger.log("Dock", (MatusConfig.dock.pinned ? "Pinned" : "Unpinned") + " dock")
            }
        }

        // Divider between the pin action and the app list.
        Rectangle {
            visible: pinButton.visible
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset // in connected mode shift towards frame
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
                        root.previewCandidate = null
                    if (root.previewApp === appEntry.appToplevel)
                        root.previewApp = null
                }

                onUnpinRequested: function (appId) {
                    root.pendingUnpinAppId = appId
                    unpinPopup.show("Unpin App", "", "Are you sure you want to remove this app from the dock?", "Unpin")
                }

                onPreviewHoverChanged: function (hovered) {
                    root.reportPreviewHover(appEntry, hovered)
                }
            }
        }

        // Divider between the app list and the launcher opener.
        Rectangle {
            visible: launcherButton.visible
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset // in connected mode shift towards frame
            implicitWidth: 2
            implicitHeight: Theming.dockIconSize * 0.6
            color: Theming.withAlpha(Theming.surfaceOn, 0.15)
        }

        MatusIconButton {
            id: launcherButton

            visible: MatusConfig.dock.showLauncherButton
            iconName: "apps"
            // Material style: primaryContainer chip, primary on hover
            iconColor: Theming.dockMaterial ? (launcherButton.hovered ? Theming.primaryOn : Theming.primaryContainerOn) : Theming.surfaceOn
            bgColor: Theming.dockMaterial ? Theming.primaryContainer : null
            hoverColor: Theming.dockMaterial ? Theming.primary : null
            iconSize: Theming.dockMaterial ? Theming.iconSizeLg : Theming.iconSizeMd
            restShape: Theming.dockMaterial ? MaterialShape.Shape.Cookie6Sided : MaterialShape.Shape.Square
            morphShape: Theming.dockMaterial ? MaterialShape.Shape.Cookie4Sided : MaterialShape.Shape.Slanted
            engage: Theming.dockMaterial ? MatusIconButton.Engage.Morph : MatusIconButton.Engage.Leap
            buttonSize: Theming.dockMaterial ? Theming.dockContainerSize : Theming.iconCircleSize
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: (root.dockAtTop ? -1 : 1) * Theming.dockConnectedYOffset // in connected mode shift towards frame

            onClicked: root.launcherRequested()
        }
    }

    // Preview feature toggled off in the Hub: tear down open state so the
    // card doesn't stay until the next hover cycle.
    Connections {
        function onPreviewEnabledChanged() {
            if (!MatusConfig.dock.previewEnabled) {
                root.previewCandidate = null
                root.previewApp = null
            }
        }

        target: MatusConfig.dock
    }

    // the preview card is shown after a 600ms delay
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

    // Confirm popup for unpinning
    MatusConfirmPopup {
        id: unpinPopup

        bar: ({
                "screen": root.panelScreen
            })
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (root.pendingUnpinAppId !== "")
                MatusTaskbarService.togglePin(root.pendingUnpinAppId)
        }
    }
}
