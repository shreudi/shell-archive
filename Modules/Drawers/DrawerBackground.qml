pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Drawer background shape: mirrors DrawersContent's animated geometry.
// Hide/reveal uses clipping
Item {
    id: root

    // --- Public API ---
    property var drawers: null

    // --- Drawer Geometry Mappings ---
    // Mirrors sourced from the content host so the geometry formulas live once.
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
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            // Suppress spring when the launcher expands into a wide panel — avoids width bounce at pill→panel threshold.
            easing.bezierCurve: (root.drawers && root.drawers.launcherActive && root.drawers.dockWidget && root.drawers.dockWidget.desiredWidth > Theming.dockPanelWidth) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on drawerHeight {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            // Suppress spring during the initial reveal slide (revealProgress < 1) to avoid a height/Y fight.
            easing.bezierCurve: (root.drawers && root.drawers.reveal && root.drawers.revealProgress < 1.0) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on drawerRevealProgress {
        NumberAnimation {
            duration: root.drawerRevealProgress > (root.drawers ? root.drawers.targetRevealProgress : 0) ? Theming.motionDurationFastEffects : Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawers && root.drawers.launcherActive) ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }

    // Drawer visuals
    Item {
        id: drawerVisuals

        readonly property real pillWidth: root.drawerWidth + 2

        width: pillWidth + 2 * Theming.bulgeSizeSm
        height: (root.drawerShapeHeight + Theming.bulgeSizeSm) * root.drawerRevealProgress
        anchors.bottom: parent.bottom
        // Overlap with the frame ring by 1px so the dock's bottom edge properly connects
        // this is because of the ring's AA-softened inner edge which is 1px wide
        anchors.bottomMargin: root.frameInset - 1
        anchors.horizontalCenter: parent.horizontalCenter
        clip: true
        layer.enabled: true
        layer.smooth: true

        Item {
            id: drawerShapes

            width: parent.width
            height: root.drawerShapeHeight
            anchors.bottom: parent.bottom

            // Main body
            ClippingRectangle {
                id: drawerBody

                x: Theming.bulgeSizeSm - 1
                width: drawerVisuals.pillWidth + 2
                height: parent.height
                anchors.bottom: parent.bottom
                antialiasing: true
                color: Theming.surfaceContainer
                topLeftRadius: root.drawerRadius
                topRightRadius: root.drawerRadius
                bottomLeftRadius: 0
                bottomRightRadius: 0
            }

            // Left concave corner
            RoundCorner {
                corner: RoundCorner.CornerEnum.BottomRight
                implicitSize: root.roundedCornerRadius
                color: Theming.surfaceContainer
                x: 0
                anchors.bottom: parent.bottom
            }

            // Right concave corner
            RoundCorner {
                corner: RoundCorner.CornerEnum.BottomLeft
                implicitSize: root.roundedCornerRadius
                color: Theming.surfaceContainer
                x: parent.width - Theming.bulgeSizeSm
                anchors.bottom: parent.bottom
            }
        }
    }
}
