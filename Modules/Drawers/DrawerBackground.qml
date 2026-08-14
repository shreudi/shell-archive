pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Drawer island background shape: handles dynamic sizing and parallel behaviors
// to prevent cross-FBO lag during launcher↔dock transitions.
Item {
    id: root

    // --- Public API ---
    property var drawers: null

    // --- Drawer Geometry Mappings ---
    readonly property bool drawerHovered: drawers && drawers.reveal
    readonly property real drawerBulge: drawers ? drawers.bulge : Theming.radiusLg
    readonly property real drawerRadius: Theming.radiusLg
    readonly property int barInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property real drawerIslandHeight: Math.max(drawerRadius + drawerBulge, drawerHeight)
    property real drawerWidth: drawers ? drawers.islandWidth : 0
    property real drawerHeight: drawers ? drawers.islandHeight : 0
    property real drawerRevealProgress: drawers ? drawers.targetRevealProgress : 0

    anchors.fill: parent

    // --- Animations ---
    Behavior on drawerWidth {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            // Suppress spring when launcher is expanding into a wide panel — avoids width bounce at pill→panel threshold.
            easing.bezierCurve: (root.drawers && root.drawers.launcherActive && root.drawers.dockWidget && root.drawers.dockWidget.desiredWidth > Theming.dockPanelWidth) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on drawerHeight {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            // Suppress spring during initial reveal slide (revealProgress < 1) to avoid height/Y fight.
            easing.bezierCurve: (root.drawers && root.drawers.reveal && root.drawers.revealProgress < 1.0) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        }
    }

    // Parallel to DrawersContent's revealProgress Behavior — prevents 1-frame cross-FBO lag on islandShapes.y.
    Behavior on drawerRevealProgress {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.drawers && root.drawers.launcherActive) ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }

    // === Drawer Background ===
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
}
