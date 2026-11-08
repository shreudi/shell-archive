pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar
import qs.Modules.Drawers
import qs.Modules.Bar.Island
import qs.Modules.Bar.Popout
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
        if (!root.isVertical && !root.isBottom && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real leftThickness: {
        if (root.isVertical && root.isLeftBar && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real rightThickness: {
        if (root.isVertical && root.isRightBar && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress)

        return root.baseThickness * root.hoverProgress
    }
    readonly property real bottomThickness: {
        if (!root.isVertical && root.isBottom && root.isHugging && root.frameRingVisible)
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
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool isVertical: bar ? bar.isVertical : false
    readonly property bool isLeftBar: bar ? bar.isLeftBar : false
    readonly property bool isRightBar: bar ? bar.isRightBar : false
    readonly property bool barHovered: bar && bar.reveal
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property real islandRevealProgress: (bar && isVertical && bar.isIslandActive && bar.islandRevealProgress !== undefined) ? bar.islandRevealProgress : barRevealProgress
    readonly property bool hasBar: {
        if (!bar)
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging
    readonly property bool isConnectedIsolated: bar ? bar.isConnectedIsolated : false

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
        Rectangle {
            id: frameFill

            anchors.fill: parent
            color: Theming.connectedSurface
            visible: root.frameRingVisible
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
                readonly property real pillWidth: (parent.width - 2 * root.barInset) * (MatusConfig.bar.width / 100)
                readonly property real pillLength: (parent.height - 2 * root.barInset) * (MatusConfig.bar.width / 100)
                readonly property bool active: root.hasBar && root.isWaterdrop && root.frameRingVisible
                readonly property real notchW: active ? (root.isVertical ? root.barContentHeight * root.barRevealProgress : pillWidth) : 0
                readonly property real notchH: active ? (root.isVertical ? pillLength : root.barContentHeight * root.barRevealProgress) : 0

                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : ((parent.width - width) / 2)
                y: root.isVertical ? ((parent.height - height) / 2) : (root.isBottom ? parent.height - height : 0)
                width: notchW
                height: notchH
                color: "white"

                transform: Translate {
                    x: root.isVertical ? 0 : (root.bar ? root.bar.orientationOffsetX : 0)
                    y: root.isVertical ? (root.bar ? root.bar.orientationOffsetY : 0) : 0
                }
            }

            // Connected-isolated island frame cutouts
            Rectangle {
                readonly property bool active: root.hasBar && root.isConnectedIsolated && root.frameRingVisible

                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : (root.barInset + (root.bar ? root.bar.islandSideMargin : 0))
                y: root.isVertical ? (root.barInset + (root.bar ? root.bar.islandSideMargin : 0)) : (root.isBottom ? parent.height - height : 0)
                width: root.isVertical ? (active ? root.barContentHeight * root.barRevealProgress : 0) : (active ? (root.bar ? root.bar.leftIslandWidth : 0) : 0)
                height: root.isVertical ? (active ? (root.bar ? root.bar.leftIslandHeight : 0) : 0) : (active ? root.barContentHeight * root.barRevealProgress : 0)
                color: "white"

                transform: Translate {
                    x: root.isVertical ? 0 : (root.bar ? root.bar.orientationOffsetX : 0)
                    y: root.isVertical ? (root.bar ? root.bar.orientationOffsetY : 0) : 0
                }
            }

            // Connected-isolated middle section cutout (when island is NOT active)
            Rectangle {
                readonly property bool active: root.hasBar && root.isConnectedIsolated && !root.bar.isIslandActive && root.frameRingVisible

                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : ((parent.width - width) / 2)
                y: root.isVertical ? ((parent.height - height) / 2) : (root.isBottom ? parent.height - height : 0)
                width: root.isVertical ? (active ? root.barContentHeight * root.barRevealProgress : 0) : (active ? (root.bar ? root.bar.middleIslandWidth : 0) : 0)
                height: root.isVertical ? (active ? (root.bar ? root.bar.middleIslandHeight : 0) : 0) : (active ? root.barContentHeight * root.barRevealProgress : 0)
                color: "white"

                transform: Translate {
                    x: root.isVertical ? 0 : (root.bar ? root.bar.orientationOffsetX : 0)
                    y: root.isVertical ? (root.bar ? root.bar.orientationOffsetY : 0) : 0
                }
            }

            // Dynamic Island connected notch frame cutout (when island IS active)
            Rectangle {
                readonly property bool active: root.hasBar && root.bar.isIslandActive && root.frameRingVisible && (root.isConnectedIsolated || root.isVertical)
                readonly property real islandW: (active && root.bar.dynamicIsland) ? (root.bar.dynamicIsland.width > 0 ? root.bar.dynamicIsland.width : root.bar.dynamicIsland.currentWidth) : 0

                anchors.horizontalCenter: parent.horizontalCenter
                y: root.isBottom ? parent.height - height : 0
                width: active ? islandW : 0
                height: active ? ((root.isBottom ? root.bottomThickness : root.topThickness) + 2) * root.islandRevealProgress : 0
                color: "white"

                transform: Translate {
                    x: root.isVertical ? 0 : (root.bar ? root.bar.orientationOffsetX : 0)
                    y: root.isVertical ? (root.bar ? root.bar.orientationOffsetY : 0) : 0
                }
            }

            Rectangle {
                readonly property bool active: root.hasBar && root.isConnectedIsolated && root.frameRingVisible

                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : (parent.width - root.barInset - (root.bar ? root.bar.islandSideMargin : 0) - (root.bar ? root.bar.rightIslandWidth : 0))
                y: root.isVertical ? (parent.height - height - (root.barInset + (root.bar ? root.bar.islandSideMargin : 0))) : (root.isBottom ? parent.height - height : 0)
                width: root.isVertical ? (active ? root.barContentHeight * root.barRevealProgress : 0) : (active ? (root.bar ? root.bar.rightIslandWidth : 0) : 0)
                height: root.isVertical ? (active ? (root.bar ? root.bar.rightIslandHeight : 0) : 0) : (active ? root.barContentHeight * root.barRevealProgress : 0)
                color: "white"

                transform: Translate {
                    x: root.isVertical ? 0 : (root.bar ? root.bar.orientationOffsetX : 0)
                    y: root.isVertical ? (root.bar ? root.bar.orientationOffsetY : 0) : 0
                }
            }
        }

        // === 2. Bar Background ===
        BarBackground {
            bar: root.bar
            targetScreen: root.targetScreen
            frameRingVisible: root.frameRingVisible
            frameThickness: root.isVertical ? (root.isLeftBar ? root.leftThickness : root.rightThickness) : (root.isBottom ? root.bottomThickness : root.topThickness)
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

        // === 5. Dock Preview Background ===
        DockPreviewBackground {
            drawers: root.drawers
        }

        // === 6. Dynamic Island Connected Background ===
        IslandConnectedBackground {
            bar: root.bar
            frameThickness: root.isBottom ? root.bottomThickness : root.topThickness
        }
    }
}
