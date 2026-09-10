pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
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
            // Suppress spring when the launcher expands into a wide panel — avoids width bounce at pill→panel threshold.
            //type: (root.drawers && root.drawers.launcherActive && root.drawers.dockWidget && root.drawers.dockWidget.desiredWidth > Theming.dockPanelWidth) ? MatusAnim.DefaultEffects : MatusAnim.DefaultSpatial
        }
    }

    Behavior on drawerHeight {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
            // Suppress spring during the initial reveal slide (revealProgress < 1) to avoid a height/Y fight.
            //type: (root.drawers && root.drawers.reveal && root.drawers.revealProgress < 1.0) ? MatusAnim.DefaultEffects : MatusAnim.DefaultSpatial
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

            // Left concave fillet (pinned to native left anchor)
            Item {
                id: leftFillet
                anchors.left: parent.left
                width: root.roundedCornerRadius
                height: root.roundedCornerRadius
                anchors.bottom: parent.bottom
                clip: true

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomRight
                    implicitSize: root.roundedCornerRadius
                    color: Theming.surface
                    anchors.bottom: parent.bottom
                }
            }

            // Right concave fillet (pinned natively to the moving right edge!)
            Item {
                id: rightFillet
                anchors.right: parent.right
                width: root.roundedCornerRadius
                height: root.roundedCornerRadius
                anchors.bottom: parent.bottom
                clip: true

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomLeft
                    implicitSize: root.roundedCornerRadius
                    color: Theming.surface
                    anchors.bottom: parent.bottom
                }
            }

            // Main body (stretches implicitly between the two fillets)
            ClippingRectangle {
                id: drawerBody

                // This replaces the manual `x` and `width` calculations.
                // The -1 margins maintain your 1px overlap to prevent rendering seams.
                anchors.left: leftFillet.right
                anchors.leftMargin: -1
                anchors.right: rightFillet.left
                anchors.rightMargin: -1

                height: parent.height
                anchors.bottom: parent.bottom
                antialiasing: true
                color: Theming.surface
                topLeftRadius: root.drawerRadius
                topRightRadius: root.drawerRadius
                bottomLeftRadius: 0
                bottomRightRadius: 0
            }
        }
    }
}
