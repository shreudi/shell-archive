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

        // === 1. Shell Frame ===
        // Old inverted-mask frame; the blob field replaces it behind blobChrome
        // (deleted with the flag at Phase 7).
        Rectangle {
            id: frameFill

            anchors.fill: parent
            color: Theming.connectedSurface
            visible: root.frameRingVisible && !MatusConfig.appearance.blobChrome
            layer.enabled: true

            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: frameMask
                maskInverted: true
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }

        Item {
            id: frameMask

            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                x: root.leftThickness
                y: root.topThickness
                width: parent.width - (root.leftThickness + root.rightThickness)
                height: parent.height - (root.topThickness + root.bottomThickness)
                radius: root.innerRadius
                color: "white"
                visible: width > 0 && height > 0
            }

            // Waterdrop notch mask: replaces the frame behind the pill so there is no visual overlap.
            // Hidden by setting width/height to 0 instead of `visible: false` so on startup the mask updates properly.
            Rectangle {
                x: root.waterdropNotchRect.x
                y: root.waterdropNotchRect.y
                width: root.waterdropNotchRect.width
                height: root.waterdropNotchRect.height
                color: "white"

                transform: Translate {
                    x: root.offsetDelta.x
                    y: root.offsetDelta.y
                }
            }

            // Connected-isolated island frame cutouts
            Rectangle {
                x: root.leftCutRect.x
                y: root.leftCutRect.y
                width: root.leftCutRect.width
                height: root.leftCutRect.height
                color: "white"

                transform: Translate {
                    x: root.offsetDelta.x
                    y: root.offsetDelta.y
                }
            }

            // Connected-isolated middle section cutout (when island is NOT active)
            Rectangle {
                x: root.middleCutRect.x
                y: root.middleCutRect.y
                width: root.middleCutRect.width
                height: root.middleCutRect.height
                color: "white"

                transform: Translate {
                    x: root.offsetDelta.x
                    y: root.offsetDelta.y
                }
            }

            // Dynamic Island connected notch frame cutout (when island IS active)
            Rectangle {
                readonly property bool active: root.hasBar && root.bar.geometry.isDynamicIslandActive && root.frameRingVisible && (root.isConnectedIsolated || root.barOrientation === BarGeometry.Orientation.Vertical)
                readonly property real islandW: (active && root.bar.dynamicIsland) ? (root.bar.dynamicIsland.width > 0 ? root.bar.dynamicIsland.width : root.bar.dynamicIsland.currentWidth) : 0

                anchors.horizontalCenter: parent.horizontalCenter
                y: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? parent.height - height : 0
                width: active ? islandW : 0
                height: active ? (((root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.bottomThickness : root.topThickness) + 2) * root.dynamicIslandRevealProgress : 0
                color: "white"

                transform: Translate {
                    x: root.offsetDelta.x
                    y: root.offsetDelta.y
                }
            }

            Rectangle {
                x: root.rightCutRect.x
                y: root.rightCutRect.y
                width: root.rightCutRect.width
                height: root.rightCutRect.height
                color: "white"

                transform: Translate {
                    x: root.offsetDelta.x
                    y: root.offsetDelta.y
                }
            }
        }

        // === 2. Bar Background ===
        BarBackgrounds.BarBackground {
            bar: root.bar
            targetScreen: root.targetScreen
            frameRingVisible: root.frameRingVisible
            frameThickness: root.barOrientation === BarGeometry.Orientation.Vertical ? (root.barEdge === BarGeometry.Edge.Start ? root.leftThickness : root.rightThickness) : ((root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.bottomThickness : root.topThickness)
        }

        // === 3. Drawer Background ===
        DrawerBackground {
            id: drawerBg

            drawers: root.drawers
        }

        // === 4. Bar Popout Background ===
        BarPopoutBackground {
            hasBar: root.hasBar
        }

        // === 4b. Sidebar Background ===
        BarSidebar.SidebarBackground {
            bar: root.bar
            targetScreen: root.targetScreen
            frameThickness: (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.End) ? root.leftThickness : root.rightThickness
        }

        // === 5. Dock Preview Background ===
        DockPreviewBackground {
            drawers: root.drawers
        }

        // === 6. Dynamic Island Connected Background ===
        IslandConnectedBackground {
            bar: root.bar
            frameThickness: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.bottomThickness : root.topThickness
        }

        // === 1b. Blob Field Frame ===
        // The SDF field's frame member replaces frameFill/frameMask behind blobChrome:
        // thicknesses and inner radius come from the same single-source root bindings
        // (hugging-bar blend and fullscreen hover fade included), and the waterdrop /
        // island notch cutouts become unions once their feeders arrive (Phases 3/6).
        // The test pill + satellite are the Phase 1/2 dev harness — removed when the
        // bar feeder lands.
        BlobField {
            id: shellField

            property bool _blobOut: true
            readonly property real _pillTl: _blobOut ? 28 : 0
            readonly property real _satX: _blobOut ? 500 : 380

            visible: MatusConfig.appearance.blobChrome
            anchors.fill: parent
            tint: Theming.connectedSurface
            floatAlpha: Theming.floatSurfaceOpacity
            smoothing: 14
            framed: root.frameRingVisible
            frameLeft: root.leftThickness
            frameTop: root.topThickness
            frameRight: root.rightThickness
            frameBottom: root.bottomThickness
            frameRadius: root.innerRadius
            shapes: [
                {
                    id: "pill",
                    x: 120,
                    y: 200,
                    width: 280,
                    height: 56,
                    corners: {
                        tl: _pillTl,
                        tr: 28,
                        br: 28,
                        bl: 28
                    },
                    joins: "frame"
                },
                {
                    id: "satellite",
                    x: _satX,
                    y: 214,
                    width: 90,
                    height: 28,
                    radius: 14,
                    joins: "pill"
                }
            ]

            Behavior on _pillTl {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on _satX {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            Timer {
                running: shellField.visible
                interval: 1800
                repeat: true
                onTriggered: shellField._blobOut = !shellField._blobOut
            }
        }
    }
}
