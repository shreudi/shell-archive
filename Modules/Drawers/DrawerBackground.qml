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
        height: (root.drawerShapeHeight + Theming.bulgeSizeSm) * root.drawerRevealProgress
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.frameInset - 1
        anchors.horizontalCenter: parent.horizontalCenter

        // standard hardware clipping handles the slicing smoothly
        // without integer-snapping jitter from layer textures
        clip: true

        Item {
            id: drawerShapes

            width: parent.width
            height: root.drawerShapeHeight
            anchors.bottom: parent.bottom

            // One SDF silhouette: rounded-top body flaring into the screen
            // bottom edge via bottom concave fillets — no seam overlaps.
            MatusHugCard {
                anchors.fill: parent
                color: Theming.surface
                connectBottom: true
                bodyX: root.roundedCornerRadius
                bodyWidth: width - 2 * root.roundedCornerRadius
                topLeftRadius: root.drawerRadius
                topRightRadius: root.drawerRadius
                fillets: [
                    {
                        "x": 0,
                        "y": parent.height - root.roundedCornerRadius,
                        "size": root.roundedCornerRadius,
                        "corner": RoundCorner.CornerEnum.BottomRight
                    },
                    {
                        "x": parent.width - root.roundedCornerRadius,
                        "y": parent.height - root.roundedCornerRadius,
                        "size": root.roundedCornerRadius,
                        "corner": RoundCorner.CornerEnum.BottomLeft
                    }
                ]
            }
        }
    }
}
