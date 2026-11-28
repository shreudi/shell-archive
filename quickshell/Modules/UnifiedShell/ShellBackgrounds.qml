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

    // --- Public API ---
    property var targetScreen: null
    property var bar: null
    property var drawers: null

    // --- Screen & Monitor State ---
    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)

    // --- Frame Ring Geometry ---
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

    // --- Bar Geometry Mappings ---
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool barHovered: bar && bar.state.barReveal
    readonly property real barRevealProgress: bar ? bar.state.revealProgress : 1
    readonly property real dynamicIslandRevealProgress: (bar && root.barOrientation === BarGeometry.Orientation.Vertical && bar.geometry.isDynamicIslandActive && bar.state.dynamicIslandRevealProgress !== undefined) ? bar.state.dynamicIslandRevealProgress : barRevealProgress
    readonly property bool hasBar: {
        if (!bar)
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property real barContentHeight: bar ? bar.geometry.thickness : 0
    readonly property bool isWaterdrop: bar && bar.geometry.isWaterdrop
    readonly property bool isHugging: bar && bar.geometry.isHugging
    readonly property bool isConnectedIsolated: bar ? bar.geometry.isConnectedIsolated : false

    // --- Frame Cutout Geometry ---
    // Side frame cutouts are written once in along/across space and projected
    // through BarGeometry; the island notch stays top-centered by design.
    readonly property bool isStartEdge: barEdge === BarGeometry.Edge.Start
    readonly property real windowAlong: bar && bar.geometry ? (root.barOrientation === BarGeometry.Orientation.Vertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real windowAcross: bar && bar.geometry ? (root.barOrientation === BarGeometry.Orientation.Vertical ? bar.geometry.windowWidth : bar.geometry.windowHeight) : 0
    readonly property real sideMargin: bar && bar.geometry ? (bar.geometry.frameInset + bar.geometry.sectionIslandSideMargin) : 0
    readonly property bool waterdropActive: hasBar && isWaterdrop && frameRingVisible
    readonly property bool leftCutActive: hasBar && isConnectedIsolated && frameRingVisible
    readonly property bool middleCutActive: hasBar && isConnectedIsolated && (!bar.geometry.isDynamicIslandActive || root.barOrientation === BarGeometry.Orientation.Vertical) && frameRingVisible
    readonly property bool rightCutActive: hasBar && isConnectedIsolated && frameRingVisible
    readonly property real waterdropCutAlongSize: waterdropActive && bar && bar.geometry ? bar.geometry.length : 0
    readonly property real waterdropCutAcrossSize: waterdropActive && bar && bar.geometry ? (bar.geometry.thickness * barRevealProgress) : 0
    readonly property real leftCutAlongSize: leftCutActive && bar ? bar.leftSectionAlongSize : 0
    readonly property real leftCutAcrossSize: leftCutActive && bar && bar.geometry ? (bar.geometry.thickness * barRevealProgress) : 0
    readonly property real middleCutAlongSize: middleCutActive && bar ? bar.middleSectionAlongSize : 0
    readonly property real middleCutAcrossSize: middleCutActive && bar && bar.geometry ? (bar.geometry.thickness * barRevealProgress) : 0
    readonly property real rightCutAlongSize: rightCutActive && bar ? bar.rightSectionAlongSize : 0
    readonly property real rightCutAcrossSize: rightCutActive && bar && bar.geometry ? (bar.geometry.thickness * barRevealProgress) : 0
    readonly property var waterdropNotchRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: (root.windowAlong - root.waterdropCutAlongSize) / 2,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.waterdropCutAcrossSize),
        alongSize: root.waterdropCutAlongSize,
        acrossSize: root.waterdropCutAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var leftCutRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.sideMargin,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.leftCutAcrossSize),
        alongSize: root.leftCutAlongSize,
        acrossSize: root.leftCutAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var middleCutRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: (root.windowAlong - root.middleCutAlongSize) / 2,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.middleCutAcrossSize),
        alongSize: root.middleCutAlongSize,
        acrossSize: root.middleCutAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var rightCutRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.windowAlong - root.rightCutAlongSize - root.sideMargin,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.rightCutAcrossSize),
        alongSize: root.rightCutAlongSize,
        acrossSize: root.rightCutAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var offsetDelta: bar && bar.geometry ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

    // --- Drawer Geometry Mappings ---
    readonly property bool drawerHovered: drawers && drawers.reveal
    readonly property real panelRevealProgress: drawerBg.panelRevealProgress

    // --- Child Objects ---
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

        // === 2. Bar Background ===
        BarBackgrounds.BarBackground {
            id: barBg

            bar: root.bar
            targetScreen: root.targetScreen
            frameRingVisible: root.frameRingVisible
        }

        // === 3. Drawer Background ===
        DrawerBackground {
            id: drawerBg

            drawers: root.drawers
            frameActive: root.frameRingVisible
        }

        // === 4. Bar Popout Background ===
        BarPopoutBackground {
            id: popoutBg

            hasBar: root.hasBar
        }

        // === 4b. Sidebar Background ===
        BarSidebar.SidebarBackground {
            id: sidebarBg

            bar: root.bar
            targetScreen: root.targetScreen
            frameThickness: (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.End) ? root.leftThickness : root.rightThickness
        }

        // === 5. Dock Preview Background ===
        DockPreviewBackground {
            id: dockPreviewBg

            drawers: root.drawers
        }

        // === 6. Dynamic Island Connected Background ===
        IslandConnectedBackground {
            id: islandBg

            bar: root.bar
            frameActive: root.frameRingVisible
        }

        // === 1. Shell Frame & Blob Field ===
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
