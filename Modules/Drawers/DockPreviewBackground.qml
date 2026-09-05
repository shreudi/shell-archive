pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Background card of the dock hover preview, rendered inside the shell
// backgrounds layer (z1) so it shares the single blur sample + shadow with
// the drawer. Geometry mirrors the DockPreview content host through
// DrawersContent's preview contract — the contract carries final geometry,
// so values bind live with no local Behaviors; only opacity fades, using the
// same tokens as the content fade to keep the two layers in sync (cross-FBO
// sync rationale: see DrawerBackground header).
Item {
    id: root

    // --- Public API ---
    property var drawers: null

    readonly property bool previewVisible: drawers ? drawers.previewBgVisible : false

    anchors.fill: parent
    visible: opacity > 0.01
    opacity: previewVisible ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    // Floating-mode card, same surface + radius vocabulary as the drawer body.
    Rectangle {
        visible: root.previewVisible
        x: root.drawers ? root.drawers.previewBgX : 0
        y: root.drawers ? root.drawers.previewBgY : 0
        width: root.drawers ? root.drawers.previewBgWidth : 0
        height: root.drawers ? root.drawers.previewBgHeight : 0
        radius: Theming.radiusLg
        color: Theming.surfaceContainer
    }
}
