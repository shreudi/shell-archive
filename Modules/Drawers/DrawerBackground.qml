pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Drawer background shape: mirrors DrawersContent's animated geometry
// The background morphs in parallel with the content
// parallel animation prevents 1-frame cross-FBO lag during launcher -> dock transitions.
Item {
    id: root

    // --- Public API ---
    property var drawers: null

    // --- Drawer Geometry Mappings ---
    // Mirrors sourced from the content host so the geometry formulas live once.
    readonly property int frameInset: drawers ? drawers.frameInset : 0
    readonly property int overshootBuffer: drawers ? drawers.overshootBuffer : 0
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
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawers && root.drawers.launcherActive) ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }

    // Drawer visuals — clipped container sized to the animated drawer geometry.
    Item {
        id: drawerVisuals

        width: root.drawerWidth + (root.roundedCornerRadius * 2)
        height: root.drawerShapeHeight + root.overshootBuffer
        anchors.bottom: parent.bottom
        // Overlap the frame ring by 1px so the dock's opaque flat bottom covers the ring's AA-softened inner edge.
        anchors.bottomMargin: root.frameInset - 1
        anchors.horizontalCenter: parent.horizontalCenter
        clip: true

        Item {
            id: drawerShapes

            x: 0
            y: root.overshootBuffer + (root.drawerShapeHeight * (1 - root.drawerRevealProgress))
            width: parent.width
            height: root.drawerShapeHeight

            // Main body: ClippingRectangle with two rounded top corners,
            // flanked by two RoundCorners extending the bottom edge into the screen.
            ClippingRectangle {
                id: drawerBody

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
                implicitSize: root.roundedCornerRadius
                color: Theming.surfaceContainer
                anchors.bottom: parent.bottom
                anchors.right: drawerBody.left
                anchors.rightMargin: -1
            }

            RoundCorner {
                corner: RoundCorner.CornerEnum.BottomLeft
                implicitSize: root.roundedCornerRadius
                color: Theming.surfaceContainer
                anchors.bottom: parent.bottom
                anchors.left: drawerBody.right
                anchors.leftMargin: -1
            }
        }
    }
}
