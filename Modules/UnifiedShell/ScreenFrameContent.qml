pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property var targetScreen: null
    property var barWindow: null
    property var drawersWindow: null

    // --- Screen & Monitor State ---
    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

    // --- Frame Ring Geometry ---
    readonly property int baseThickness: MatusConfig.screenFrameThickness
    readonly property bool frameRingVisible: MatusConfig.barMode === "connected" && !fullscreen
    // In fullscreen: fade in only when bar or drawer is hovered; otherwise full opacity.
    readonly property real hoverProgress: {
        if (!frameRingVisible)
            return 0;

        if (fullscreen) {
            if (barHovered || drawerHovered)
                return Math.max(barRevealProgress, drawerRevealProgress);

            return 0;
        }
        return 1;
    }
    // Top: in hugging mode the bar IS the top frame strip — blend from bar height to base ring as bar retracts.
    readonly property real topThickness: {
        if (root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress);

        return root.baseThickness * root.hoverProgress;
    }
    readonly property real leftThickness: root.baseThickness * root.hoverProgress
    readonly property real rightThickness: root.baseThickness * root.hoverProgress
    readonly property real bottomThickness: root.baseThickness * root.hoverProgress
    readonly property real innerRadius: {
        if (fullscreen) {
            if (!barHovered && !drawerHovered)
                return 0;

            return MatusConfig.screenCornerRadius * Math.max(barRevealProgress, drawerRevealProgress);
        }
        return MatusConfig.screenCornerRadius;
    }

    // --- Bar Geometry Mappings ---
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
    readonly property bool isFloat: barWindow && barWindow.isFloat
    readonly property bool isWaterdrop: barWindow && barWindow.isWaterdrop
    readonly property bool isHugging: barWindow && barWindow.isHugging
    // In connected mode use surfaceContainer so the bar and frame share a unified color tier.
    readonly property color barColor: root.frameRingVisible ? Theming.surfaceContainer : (barWindow ? barWindow.barColor : Theming.surface)

    // --- Drawer Geometry Mappings ---
    readonly property bool drawerHovered: drawersWindow && drawersWindow.reveal
    readonly property real drawerBulge: drawersWindow ? drawersWindow.bulge : Theming.radiusLg
    readonly property real drawerRadius: Theming.radiusLg
    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property real drawerIslandHeight: Math.max(drawerRadius + drawerBulge, drawerHeight)
    property real drawerWidth: drawersWindow ? drawersWindow.islandWidth : 0
    property real drawerHeight: drawersWindow ? drawersWindow.islandHeight : 0
    property real drawerRevealProgress: drawersWindow ? drawersWindow.targetRevealProgress : 0

    // --- Animations ---
    Behavior on drawerWidth {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            // Suppress spring when launcher is expanding into a wide panel — avoids width bounce at pill→panel threshold.
            easing.bezierCurve: (root.drawersWindow && root.drawersWindow.launcherActive && root.drawersWindow.dockWidget && root.drawersWindow.dockWidget.desiredWidth > Theming.dockPanelWidth) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on drawerHeight {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            // Suppress spring during initial reveal slide (revealProgress < 1) to avoid height/Y fight.
            easing.bezierCurve: (root.drawersWindow && root.drawersWindow.reveal && root.drawersWindow.revealProgress < 1.0) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    // Parallel to DrawersContent's revealProgress Behavior — prevents 1-frame cross-FBO lag on islandShapes.y.
    Behavior on drawerRevealProgress {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawersWindow && root.drawersWindow.launcherActive) ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }

    // --- Child Objects ---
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

            // Waterdrop notch: punches out the full pill height from the frame ring so no frame pixels
            // bleed behind the pill. Uses conditional size (NOT visible) so the item stays in the
            // render tree — geometry changes propagate through the visible:false parent's layer.
            // A visible:false binding would leave the mask stale on startup until a manual property change.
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
        // Float mode: centered floating capsule.
        Item {
            id: floatBarBg

            visible: root.hasBar && root.isFloat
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
                radius: MatusConfig.barFloatRadius
                color: root.barColor
            }
        }

        // Waterdrop mode: centered pill merging into the frame ring flush at y=0.
        Item {
            id: waterdropBarBgContainer

            visible: root.hasBar && root.isWaterdrop
            anchors.fill: parent

            Item {
                id: waterdropBarClip

                readonly property real pillWidth: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100) + 2

                width: pillWidth + 2 * Theming.radiusLg
                // add Theming.radiusLg padding so bottom rounded corners aren't clipped by FBO boundaries when fully revealed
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

                    // Flat top (flush with screen edge / hidden behind frame ring), rounded bottom forms the drop.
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

                    // Left concave blob bridging pill to frame ring
                    RoundCorner {
                        x: 0
                        y: root.topThickness - 1
                        implicitSize: Theming.radiusLg
                        corner: RoundCorner.CornerEnum.TopRight
                        color: root.barColor
                    }

                    // Right concave blob bridging pill to frame ring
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

        // Hugging (connected) mode: bar IS the top strip of the frame ring.
        // This bg is only needed when there is no frame ring active.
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
            height: root.drawerIslandHeight + root.overshootBuffer
            anchors.bottom: parent.bottom
            // Overlap frame ring by 1px so the dock's opaque flat bottom covers the ring's AA-softened inner edge.
            anchors.bottomMargin: root.barInset - 1
            anchors.horizontalCenter: parent.horizontalCenter
            clip: true

            Item {
                id: islandShapes

                x: 0
                y: root.overshootBuffer + (root.drawerIslandHeight * (1 - root.drawerRevealProgress))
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

        // === 4. Active Overlay Background ===
        Item {
            id: activeOverlayBg

            readonly property var activeOverlay: MatusOverlays.activeOverlay
            // Overlays only load on the primary screen (overlaysLoader gate);
            // hasBar is false on secondary monitors, preventing ghost backgrounds.
            readonly property bool hasOverlay: activeOverlay !== null && root.hasBar

            visible: hasOverlay
            // make sure to clip so the rounded corner also get clipped on close anim
            clip: true
            x: hasOverlay ? activeOverlay.bgX : 0
            y: hasOverlay ? activeOverlay.bgY : 0
            width: hasOverlay ? activeOverlay.bgWidth : 0
            height: hasOverlay ? activeOverlay.bgHeight : 0

            Rectangle {
                visible: parent.hasOverlay && !parent.activeOverlay.isConnected
                anchors.fill: parent
                radius: Theming.radiusLg
                color: Theming.surfaceContainer
            }

            // Expose activeOverlay one level down: the ClippingRectangle/RoundCorner
            // children reference parent.activeOverlay, but without this alias their
            // parent is *this* Item (which otherwise has no activeOverlay property,
            // resolving to undefined → ClippingRectangle width collapses to 0).
            Item {
                id: connectedOverlayBg

                readonly property var activeOverlay: activeOverlayBg.activeOverlay

                visible: parent.hasOverlay && parent.activeOverlay.isConnected
                anchors.fill: parent

                ClippingRectangle {
                    x: (parent.activeOverlay && (parent.activeOverlay.isRight || parent.activeOverlay.doubleRoundedCorners)) ? parent.activeOverlay.roundedCornerRadius - 1 : 0
                    y: 0
                    width: parent.activeOverlay ? (parent.activeOverlay.popupWidth + (parent.activeOverlay.doubleRoundedCorners ? 2 : ((parent.activeOverlay.isRight || parent.activeOverlay.isLeft) ? 1 : 0)) + (parent.activeOverlay.tuckRight ? 1 : 0)) : 0
                    height: parent.height - (parent.activeOverlay ? parent.activeOverlay.bottomCornerSize * parent.activeOverlay.contentSpatialProgress : 0)
                    color: Theming.surface
                    topLeftRadius: 0
                    topRightRadius: 0
                    bottomLeftRadius: (parent.activeOverlay && parent.activeOverlay.isLeft && parent.activeOverlay.isBarHugging) ? 0 : Theming.radiusLg
                    bottomRightRadius: (parent.activeOverlay && parent.activeOverlay.isRight && parent.activeOverlay.isBarHugging) ? 0 : Theming.radiusLg
                }

                RoundCorner {
                    visible: !!parent.activeOverlay && (parent.activeOverlay.isRight || parent.activeOverlay.doubleRoundedCorners)
                    x: 0
                    y: 0
                    implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
                    corner: RoundCorner.CornerEnum.TopRight
                    color: Theming.surface
                }

                RoundCorner {
                    visible: !!parent.activeOverlay && (parent.activeOverlay.isLeft || parent.activeOverlay.doubleRoundedCorners)
                    // tuckLeft shifts the whole bg item 1px into the frame, so this blob
                    // (which must stay aligned with the content's right edge) re-aligns +1.
                    x: parent.activeOverlay ? (parent.activeOverlay.doubleRoundedCorners ? parent.activeOverlay.popupWidth + parent.activeOverlay.roundedCornerRadius : parent.activeOverlay.popupWidth + (parent.activeOverlay.tuckLeft ? 1 : 0)) : 0
                    y: 0
                    implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
                    corner: RoundCorner.CornerEnum.TopLeft
                    color: Theming.surface
                }

                RoundCorner {
                    visible: !!parent.activeOverlay && parent.activeOverlay.isRight && parent.activeOverlay.isBarHugging
                    // tuckRight extends the body 1px into the frame — keep this bulge flush with the body's right edge.
                    x: parent.activeOverlay ? (parent.activeOverlay.doubleRoundedCorners ? parent.activeOverlay.popupWidth + parent.activeOverlay.roundedCornerRadius : parent.activeOverlay.popupWidth + (parent.activeOverlay.tuckRight ? 1 : 0)) : 0
                    y: parent.height - (parent.activeOverlay ? parent.activeOverlay.bottomCornerSize * parent.activeOverlay.contentSpatialProgress : 0)
                    implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
                    corner: RoundCorner.CornerEnum.TopRight
                    color: Theming.surface
                }

                RoundCorner {
                    visible: !!parent.activeOverlay && parent.activeOverlay.isLeft && parent.activeOverlay.isBarHugging
                    x: (parent.activeOverlay && (parent.activeOverlay.isRight || parent.activeOverlay.doubleRoundedCorners)) ? parent.activeOverlay.roundedCornerRadius - 1 : 0
                    y: parent.height - (parent.activeOverlay ? parent.activeOverlay.bottomCornerSize * parent.activeOverlay.contentSpatialProgress : 0)
                    implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
                    corner: RoundCorner.CornerEnum.TopLeft
                    color: Theming.surface
                }
            }
        }
    }
}
