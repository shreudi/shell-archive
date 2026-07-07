pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

Item {
    id: root

    // --- Target Screen & Monitor ---
    property var targetScreen: null
    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

    // --- Frame Ring State ---
    property var barWindow: null
    property var drawersWindow: null
    readonly property int _baseThickness: MatusConfig.screenFrameThickness
    readonly property bool frameRingVisible: MatusConfig.barMode === "connected" && !fullscreen
    // Base ring visibility progress: 0 when frame hidden, 1 normal, animated on fullscreen hover.
    readonly property real _hoverProgress: {
        if (!frameRingVisible)
            return 0;

        if (fullscreen) {
            if (barHovered || drawerHovered)
                return Math.max(barRevealProgress, drawerRevealProgress);

            return 0;
        }
        return 1;
    }
    // Per-side frame thickness. Left/right/bottom are uniform (base × hover progress).
    // Top: when the connected bar is contained, it REPLACES the top frame strip (the bar
    // IS the top of the frame) — peninsula height tracks the bar, blending back to the
    // base ring as the bar retracts. Waterdrop merges via its own flush pill (no peninsula).
    readonly property real topThickness: {
        if (root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root._baseThickness * root._hoverProgress * (1 - root.barRevealProgress);

        return root._baseThickness * root._hoverProgress;
    }
    readonly property real leftThickness: root._baseThickness * root._hoverProgress
    readonly property real rightThickness: root._baseThickness * root._hoverProgress
    readonly property real bottomThickness: root._baseThickness * root._hoverProgress
    readonly property real innerRadius: {
        if (fullscreen) {
            if (!barHovered && !drawerHovered)
                return 0;

            return MatusConfig.screenCornerRadius * Math.max(barRevealProgress, drawerRevealProgress);
        }
        return MatusConfig.screenCornerRadius;
    }

    // --- Status Bar Geometry Mappings ---
    readonly property bool barHovered: barWindow && barWindow.reveal
    readonly property real barRevealProgress: barWindow ? barWindow.revealProgress : 1
    readonly property bool hasBar: {
        if (!barWindow)
            return false;

        if (!barWindow.screen)
            return true;

        return barWindow.screen === targetScreen;
    }
    readonly property int barInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property real barContentHeight: barWindow ? barWindow.contentHeight : 0
    readonly property real barTopPad: barWindow ? barWindow.topPad : 0
    readonly property real barTranslateY: barWindow ? barWindow.revealTranslateY : 0
    readonly property bool isFlat: barWindow && barWindow.isFlat
    readonly property bool isWaterdrop: barWindow && barWindow.isWaterdrop
    readonly property bool isHugging: barWindow && barWindow.isHugging
    readonly property color barColor: root.frameRingVisible ? Theming.surfaceContainer : (barWindow ? barWindow.barColor : Theming.surface)

    // --- Drawer Background Geometry Mappings ---
    readonly property bool drawerHovered: drawersWindow && drawersWindow.reveal
    property real drawerWidth: drawersWindow ? drawersWindow.islandWidth : 0
    property real drawerHeight: drawersWindow ? drawersWindow.islandHeight : 0
    readonly property real drawerBulge: drawersWindow ? drawersWindow.bulge : Theming.radiusLg
    readonly property real drawerRadius: Theming.radiusLg
    readonly property real drawerIslandHeight: Math.max(drawerRadius + drawerBulge, drawerHeight)
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    property real drawerRevealProgress: drawersWindow ? drawersWindow.targetRevealProgress : 0

    Behavior on drawerWidth {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawersWindow && root.drawersWindow.launcherActive && root.drawersWindow.dockWidget && root.drawersWindow.dockWidget.desiredWidth > Theming.dockPanelWidth) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on drawerHeight {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawersWindow && root.drawersWindow.reveal && root.drawersWindow.revealProgress < 1.0) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    // Parallel to DrawersContent's Behavior on revealProgress — prevents 1-frame
    // cross-FBO lag on the background card's Y slide (islandShapes.y).
    Behavior on drawerRevealProgress {
        // mimic bar reveal animation progress
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawersWindow && root.drawersWindow.launcherActive) ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }

    Item {
        id: shellBackground

        opacity: MatusConfig.baseTransparency
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            paddingRect: Qt.rect(0, 0, shellBackground.width, shellBackground.height)
            shadowEnabled: true
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
            shadowBlur: Theming.shellShadowBlur
            shadowVerticalOffset: Theming.shellShadowOffsetY
            shadowHorizontalOffset: Theming.shellShadowOffsetX
        }

        // === 1. Frame Ring ===
        Rectangle {
            id: frameFill

            anchors.fill: parent
            color: Theming.surfaceContainer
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

            // Waterdrop notch: cut the full pill height from the frame ring so frameFill
            // has zero pixels behind the entire pill area. Uses conditional dimensions
            // (NOT visible) so the item is always in the render tree — geometry changes
            // propagate through the visible:false parent's layer and trigger texture updates.
            // A visible:false binding would not propagate, causing the mask to be stale on
            // startup (before barWindow loads) and only fix after a manual property change.
            Rectangle {
                readonly property real pillWidth: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
                readonly property bool active: root.hasBar && root.isWaterdrop && root.frameRingVisible
                readonly property real notchW: active ? pillWidth : 0

                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: notchW
                height: active ? root.barContentHeight * root.barRevealProgress : 0
                color: "white"
            }
        }

        // === 2. Bar Background ===
        // Flat mode: centered floating capsule (always floating, never peninsular)
        Item {
            id: flatBarBg

            visible: root.hasBar && root.isFlat
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
            width: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
            height: root.barContentHeight

            transform: Translate {
                y: root.barTranslateY
            }

            Rectangle {
                anchors.fill: parent
                radius: MatusConfig.barFlatRadius
                color: root.barColor
            }
        }

        // Waterdrop mode: centered pill that merges INTO the frame ring.
        // The pill starts at y=0 flush with the screen edge, passing through the frame ring.
        Item {
            id: waterdropBarBgContainer

            visible: root.hasBar && root.isWaterdrop
            anchors.fill: parent

            Item {
                id: waterdropBarClip

                readonly property real pillWidth: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100) + 2

                width: pillWidth + 2 * Theming.radiusLg
                // ponytail: add Theming.radiusLg padding to prevent bottom rounded corners from being clipped by FBO boundaries when fully revealed
                height: (root.barContentHeight + Theming.radiusLg) * root.barRevealProgress
                x: (parent.width - width) / 2
                y: 0
                clip: true
                layer.enabled: true
                layer.smooth: true

                Item {
                    id: waterdropBarContent

                    width: parent.width
                    height: root.barContentHeight
                    y: 0

                    // Flat top (flush with screen edge / hidden behind the frame ring),
                    // rounded bottom corners form the waterdrop drop below the frame.
                    ClippingRectangle {
                        id: waterdropMainBody

                        x: Theming.radiusLg - 1
                        y: 0
                        width: waterdropBarClip.pillWidth + 2
                        height: parent.height
                        color: root.barColor
                        topLeftRadius: 0
                        topRightRadius: 0
                        bottomLeftRadius: root.barContentHeight / 2
                        bottomRightRadius: root.barContentHeight / 2
                    }

                    // Left-side concave "blob" bridging the pill to the bar
                    RoundCorner {
                        x: 0
                        y: root.topThickness - 1
                        implicitSize: Theming.radiusLg
                        corner: RoundCorner.CornerEnum.TopRight
                        color: root.barColor
                    }

                    // Right-side concave "blob" bridging the pill to the bar
                    RoundCorner {
                        x: parent.width - Theming.radiusLg
                        y: root.topThickness - 1
                        implicitSize: Theming.radiusLg
                        corner: RoundCorner.CornerEnum.TopLeft
                        color: root.barColor
                    }
                }
            }
        }

        // Connected mode: the bar IS the top of the frame ring.
        // When the frame is active the peninsula mask already fills the bar area —
        // this bg is only needed when there's no frame (or containBar is off).
        Item {
            id: huggingBarBg

            visible: root.hasBar && root.isHugging && !root.frameRingVisible
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: root.barInset
            anchors.rightMargin: root.barInset
            anchors.topMargin: root.barInset
            height: root.barContentHeight
            transform: Translate {
                y: root.barTranslateY
            }

            Rectangle {
                anchors.fill: parent
                color: root.barColor
            }
        }

        // === 3. Drawer Background ===
        Item {
            id: islandVisuals

            width: root.drawerWidth + (root.drawerBulge * 2)
            height: root.drawerIslandHeight + root._overshootBuffer
            anchors.bottom: parent.bottom
            // Overlap the frame ring by 1px so the dock's opaque flat bottom covers
            // the frame's texture-softened inner edge (the ring is painted through a
            // MultiEffect mask, so its edge is ~1px AA; an exact touch leaves a hairline
            // gap). Safe now that the dock renders direct + opaque when framed (layer
            // off above) — opaque-over-frame is single coverage, no double-stack line.
            anchors.bottomMargin: root.barInset - 1
            anchors.horizontalCenter: parent.horizontalCenter
            clip: true

            Item {
                id: islandShapes

                x: 0
                y: root._overshootBuffer + (root.drawerIslandHeight * (1 - root.drawerRevealProgress))
                width: parent.width
                height: root.drawerIslandHeight

                ClippingRectangle {
                    id: islandMainBody

                    width: root.drawerWidth
                    height: parent.height
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    antialiasing: true
                    color: Theming.surfaceContainer
                    topLeftRadius: root.drawerRadius
                    topRightRadius: root.drawerRadius
                    bottomLeftRadius: 0
                    bottomRightRadius: 0
                }

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomRight
                    implicitSize: root.drawerBulge
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 0
                    anchors.right: islandMainBody.left
                    anchors.rightMargin: -1
                }

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomLeft
                    implicitSize: root.drawerBulge
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 0
                    anchors.left: islandMainBody.right
                    anchors.leftMargin: -1
                }
            }
        }
    }
}
