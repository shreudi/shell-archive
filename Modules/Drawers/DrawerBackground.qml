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
    readonly property int frameInset: drawers ? drawers.frameInset : 0
    readonly property real roundedCornerRadius: drawers ? drawers.roundedCornerRadius : Theming.bulgeSizeSm
    readonly property real drawerRadius: Theming.radiusLg
    // Float capsule corner radius — raw px like bar.floatRadius; connected mode always uses drawerRadius
    readonly property real floatRadius: MatusConfig.dock.floatRadius
    readonly property bool isFloat: MatusConfig.dock.mode === "float"
    readonly property real drawerShapeHeight: Math.max(drawerRadius + roundedCornerRadius, drawerHeight)
    property real drawerWidth: drawers ? drawers.targetWidth : 0
    property real drawerHeight: drawers ? drawers.targetHeight : 0
    property real drawerRevealProgress: drawers ? drawers.targetRevealProgress : 0

    anchors.fill: parent

    // --- Animations ---
    Behavior on drawerWidth {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on drawerHeight {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    Behavior on drawerRevealProgress {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    // Drawer visuals
    Item {
        id: drawerVisuals

        readonly property real pillWidth: root.drawerWidth + 2

        width: pillWidth + 2 * Theming.bulgeSizeSm
        // Float mode keeps full height and slides rigidly; connected mode grows a clip curtain.
        height: root.isFloat ? root.drawerShapeHeight : (root.drawerShapeHeight + Theming.bulgeSizeSm) * root.drawerRevealProgress
        // Float self-fades (keeps the user fade in bezel mode); connected is faded
        // once by the shellBackground layer so its 1px edge bleed doesn't double-blend
        opacity: root.isFloat ? Theming.floatSurfaceOpacity : 1
        anchors.bottom: parent.bottom
        // 1px overlap only in connected mode to fuse with the frame ring/edge
        anchors.bottomMargin: root.isFloat ? root.frameInset : root.frameInset - 1
        anchors.horizontalCenter: parent.horizontalCenter

        // use clipping to hide (connected curtain only — float hides by translating off-screen)
        clip: !root.isFloat

        transform: Translate {
            y: root.isFloat ? (1 - root.drawerRevealProgress) * (root.drawerHeight + root.frameInset + Math.round(10 * Theming.paddingMultiplier)) : 0
        }

        Item {
            id: drawerShapes

            width: parent.width
            height: root.drawerShapeHeight
            anchors.bottom: parent.bottom

            // Float mode: plain rounded capsule, detached from the screen edge
            Rectangle {
                visible: root.isFloat
                anchors.bottom: parent.bottom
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
                connectBottom: true
                connectLeft: true
                connectRight: true
                bodyX: root.roundedCornerRadius
                bodyWidth: parent.width - 2 * root.roundedCornerRadius
                topLeftRadius: root.drawerRadius
                topRightRadius: root.drawerRadius
                fillets: [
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
                ]
            }
        }
    }
}
