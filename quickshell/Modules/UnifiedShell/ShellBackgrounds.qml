pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar
import qs.Modules.Drawers
import qs.Modules.Bar.Background as BarBackgrounds
import qs.Modules.Bar.Island
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Sidebar as BarSidebar
import qs.Modules.Drawers.Dock

// The whole unified shell backgrounds, renders the bar, drawers, popup and frame shape.
Item {
    id: root

    property var targetScreen: null
    property var bar: null
    property var drawers: null

    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)

    readonly property int baseThickness: MatusConfig.bar.connectedFrameThickness
    readonly property bool frameRingVisible: MatusConfig.bar.mode === "connected" && !fullscreen

    // In fullscreen: fade in only when bar or drawer is hovered; otherwise full opacity.
    readonly property real hoverProgress: {
        if (!frameRingVisible)
            return 0

        if (fullscreen) {
            if (barHovered || drawerHovered)
                return Math.max(barRevealProgress, panelRevealProgress)

            return 0
        }
        return 1
    }

    // Top / Bottom: in hugging mode the bar IS the frame strip so blend from bar height to base frame.
    readonly property real topThickness: {
        if (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.Start && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real leftThickness: {
        if (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real rightThickness: {
        if (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.End && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real bottomThickness: {
        if (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real innerRadius: {
        if (fullscreen) {
            if (!barHovered && !drawerHovered)
                return 0

            return MatusConfig.appearance.screenCornerRadius * Math.max(barRevealProgress, panelRevealProgress)
        }
        return MatusConfig.appearance.screenCornerRadius
    }

    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool barHovered: bar && bar.state.barReveal
    readonly property real barRevealProgress: bar ? bar.state.revealProgress : 1
    readonly property bool hasBar: {
        if (!bar)
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property real barContentHeight: bar ? bar.geometry.thickness : 0
    readonly property bool isHugging: bar && bar.geometry.isHugging
    readonly property bool drawerHovered: drawers && drawers.reveal
    readonly property real panelRevealProgress: drawerBg.panelRevealProgress

    Item {
        id: shellBackground

        // The ONE fade for the whole connected silhouette (resolves to 1 in bezel
        // mode, baseTransparency otherwise) — never per container, see bar-panels.md §1.4.
        opacity: Theming.connectedSurfaceOpacity
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            paddingRect: Qt.rect(0, 0, shellBackground.width, shellBackground.height)
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        BarBackgrounds.BarBackground {
            id: barBg

            bar: root.bar
            targetScreen: root.targetScreen
            frameRingVisible: root.frameRingVisible
        }

        DrawerBackground {
            id: drawerBg

            drawers: root.drawers
            frameActive: root.frameRingVisible
        }

        BarPopoutBackground {
            id: popoutBg

            hasBar: root.hasBar
        }

        BarSidebar.SidebarBackground {
            id: sidebarBg

            bar: root.bar
            targetScreen: root.targetScreen
            frameThickness: (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.End) ? root.leftThickness : root.rightThickness
        }

        DockPreviewBackground {
            id: dockPreviewBg

            drawers: root.drawers
        }

        IslandConnectedBackground {
            id: islandBg

            bar: root.bar
            frameActive: root.frameRingVisible
        }

        // One SDF field draws the frame ring (thicknesses and inner radius from the
        // same single-source root bindings — hugging-bar blend and fullscreen hover
        // fade included) and every connected silhouette from the feeder descriptors:
        // bar waterdrop/section islands, drawers, dock preview, connected popouts,
        // sidebar, dynamic-island notch. Cutouts and melts are unions.
        BlobField {
            id: shellField

            anchors.fill: parent
            tint: Theming.connectedSurface
            floatTint: Theming.surface
            floatAlpha: Theming.floatSurfaceOpacity
            smoothing: 14
            framed: root.frameRingVisible
            frameLeft: root.leftThickness
            frameTop: root.topThickness
            frameRight: root.rightThickness
            frameBottom: root.bottomThickness
            frameRadius: root.innerRadius
            shapes: [...barBg.fieldShapes, ...popoutBg.fieldShapes, ...drawerBg.fieldShapes, ...dockPreviewBg.fieldShapes, ...sidebarBg.fieldShapes, ...islandBg.fieldShapes]
        }
    }
}
