pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property var drawers: null

    // --- Drawer Geometry Mappings ---
    readonly property bool isBottom: drawers ? drawers.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool dockAtTop: isBottom
    readonly property int frameInset: drawers ? drawers.frameInset : 0
    readonly property real roundedCornerRadius: drawers ? drawers.roundedCornerRadius : MatusConfig.dock.roundCornerRadius
    readonly property real drawerRadius: Theming.radiusLg
    // Float capsule corner radius — raw px like bar.floatRadius; connected mode always uses drawerRadius
    readonly property real floatRadius: MatusConfig.dock.floatRadius
    readonly property bool isFloat: MatusConfig.dock.mode === "float"
    // Motion mirrors DrawersContent: float capsule always slides rigidly,
    // connected fused chrome always uses the clipping curtain. Shape and
    // opacity stay config-driven (isFloat); no radii are animated.
    readonly property bool launcherSlide: drawers ? drawers.launcherSlide : false
    readonly property bool slideSession: drawers ? drawers.slideSession : false
    readonly property bool useRigidSlide: isFloat
    readonly property bool useCurtain: !useRigidSlide
    readonly property real drawerShapeHeight: Math.max(drawerRadius + roundedCornerRadius, drawerHeight)
    property real drawerWidth: drawers ? drawers.targetWidth : 0
    property real drawerHeight: drawers ? drawers.targetHeight : 0
    property real drawerRevealProgress: drawers ? drawers.targetRevealProgress : 0
    // Whether the mirror is animated (used for the initial reveal animation)
    property bool mirrorAnimated: false

    onDrawersChanged: {
        if (drawers !== null)
            Qt.callLater(function () {
                mirrorAnimated = true
            })
    }

    anchors.fill: parent

    // --- Animations ---
    // Slide sessions skip size animations (off-screen snaps + frozen exit);
    // mirrors the DrawersContent height/width Behaviors so content and
    // background stay glued.
    Behavior on drawerWidth {
        enabled: !root.launcherSlide || root.drawerRevealProgress >= 1

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on drawerHeight {
        enabled: !root.launcherSlide || root.drawerRevealProgress >= 1

        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    Behavior on drawerRevealProgress {
        enabled: root.mirrorAnimated

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    // Drawer visuals
    Item {
        id: drawerVisuals

        readonly property real pillWidth: root.drawerWidth + 2

        width: pillWidth + 2 * root.roundedCornerRadius
        // Curtain keeps the shape static and clips it by reveal progress;
        // float keeps full height and translates rigidly.
        height: root.useCurtain ? (root.drawerShapeHeight + root.roundedCornerRadius) * root.drawerRevealProgress : root.drawerShapeHeight
        // Float self-fades (keeps the user fade in bezel mode); connected is faded
        // once by the shellBackground layer so its 1px edge bleed doesn't double-blend
        opacity: root.isFloat ? Theming.floatSurfaceOpacity : 1
        y: !root.dockAtTop ? (parent.height - height - (root.isFloat ? root.frameInset : root.frameInset - 1)) : (root.isFloat ? root.frameInset : root.frameInset - 1)
        anchors.horizontalCenter: parent.horizontalCenter

        // use clipping to hide on the curtain (connected fused chrome only —
        // float capsule hides by translating off-screen)
        clip: root.useCurtain

        transform: Translate {
            x: root.drawers ? root.drawers.orientationOffsetX : 0
            y: root.useRigidSlide ? ((root.dockAtTop ? -1 : 1) * (1 - root.drawerRevealProgress) * (root.drawerHeight + root.frameInset + Math.round(10 * Theming.paddingMultiplier))) : 0
        }

        Item {
            id: drawerShapes

            width: parent.width
            height: root.drawerShapeHeight
            y: !root.dockAtTop ? (parent.height - height) : 0

            // Float mode: plain rounded capsule, detached from the screen edge
            Rectangle {
                visible: root.isFloat
                y: !root.dockAtTop ? (parent.height - height) : 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.drawerWidth
                height: root.drawerHeight
                radius: root.floatRadius
                color: Theming.surface
            }

            // Connected mode: single silhouette concaved rectangle fused to the edge
            MatusConcavedRect {
                visible: !root.isFloat
                anchors.fill: parent
                color: Theming.connectedSurface
                connectBottom: !root.dockAtTop
                connectTop: root.dockAtTop
                connectLeft: true
                connectRight: true
                bodyX: root.roundedCornerRadius
                bodyWidth: parent.width - 2 * root.roundedCornerRadius
                topLeftRadius: !root.dockAtTop ? root.drawerRadius : 0
                topRightRadius: !root.dockAtTop ? root.drawerRadius : 0
                bottomLeftRadius: root.dockAtTop ? root.drawerRadius : 0
                bottomRightRadius: root.dockAtTop ? root.drawerRadius : 0
                fillets: root.roundedCornerRadius <= 0 ? [] : (!root.dockAtTop ? [
                        {
                            "x": 0,
                            "y": parent.height - root.roundedCornerRadius,
                            "size": root.roundedCornerRadius,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": parent.width - root.roundedCornerRadius,
                            "y": parent.height - root.roundedCornerRadius,
                            "size": root.roundedCornerRadius,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        }
                    ] : [
                        {
                            "x": 0,
                            "y": 0,
                            "size": root.roundedCornerRadius,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        },
                        {
                            "x": parent.width - root.roundedCornerRadius,
                            "y": 0,
                            "size": root.roundedCornerRadius,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        }
                    ])
            }
        }
    }
}
