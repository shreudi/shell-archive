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
    readonly property real floatRadius: MatusConfig.dock.floatRadius
    readonly property bool isFloat: MatusConfig.dock.mode === "float"
    // Motion comes from DrawerMotion (latched at open); shape stays
    // config-driven (isFloat), no radii are animated. Curtain/rigid
    // rendering follows the bar shape config, not the latched motion.
    readonly property bool isSlide: drawers ? drawers.motionState.isSlide : false
    readonly property bool useCurtain: !isFloat
    readonly property bool useRigidSlide: isFloat
    readonly property real panelShapeHeight: Math.max(drawerRadius + roundedCornerRadius, panelHeight)
    property real panelWidth: drawers ? drawers.panelWidth : 0
    property real panelHeight: drawers ? drawers.panelHeight : 0
    // Instant twins for slide transitions (open/exit), Morph sessions keep
    // the animated panelWidth / panelHeight below. Once a slide has fully
    // revealed, in-launcher view changes use the animated sizes.
    property real slidePanelWidth: drawers ? drawers.panelWidth : 0
    property real slidePanelHeight: drawers ? drawers.panelHeight : 0
    readonly property bool inRevealTransition: isSlide && panelRevealProgress < 1
    readonly property real visualPanelWidth: inRevealTransition ? slidePanelWidth : panelWidth
    readonly property real visualPanelHeight: inRevealTransition ? slidePanelHeight : panelHeight
    property real panelRevealProgress: drawers ? drawers.revealProgress : 0

    anchors.fill: parent

    // --- Animations ---
    // Slide motions skip size width animations
    Behavior on panelWidth {
        enabled: !root.isSlide || root.panelRevealProgress >= 1

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on panelHeight {
        enabled: !root.isSlide || root.panelRevealProgress >= 1

        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    // Drawer visuals
    Item {
        id: drawerVisuals

        readonly property real pillWidth: root.visualPanelWidth + 2

        width: pillWidth + 2 * root.roundedCornerRadius
        // Curtain keeps the shape static and clips it by reveal progress;
        // float keeps full height and translates rigidly.
        height: root.useCurtain ? (root.panelShapeHeight + root.roundedCornerRadius) * root.panelRevealProgress : root.panelShapeHeight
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
            y: root.useRigidSlide ? ((root.dockAtTop ? -1 : 1) * (1 - root.panelRevealProgress) * (root.visualPanelHeight + root.frameInset + Math.round(10 * Theming.paddingMultiplier))) : 0
        }

        Item {
            id: drawerShapes

            width: parent.width
            height: root.panelShapeHeight
            y: !root.dockAtTop ? (parent.height - height) : 0

            // Float mode: plain rounded capsule, detached from the screen edge
            Rectangle {
                visible: root.isFloat
                y: !root.dockAtTop ? (parent.height - height) : 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.visualPanelWidth
                height: root.visualPanelHeight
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
