pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Background card of the dock hover preview, rendered inside the shell
// backgrounds layer (z1) so it shares the single blur sample + shadow with
// the drawer. Connected mode look similar to bar popout.
Item {
    id: root

    // --- Public API ---
    property var drawers: null

    readonly property bool previewVisible: drawers ? drawers.previewBgVisible : false
    readonly property real cornerRadius: Theming.bulgeSizeSm

    // --- Contract Mappings ---
    readonly property real contentX: drawers ? drawers.previewBgX : 0
    readonly property real contentY: drawers ? drawers.previewBgY : 0
    readonly property real contentWidth: drawers ? drawers.previewBgWidth : 0
    readonly property real contentHeight: drawers ? drawers.previewBgHeight : 0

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

    // Silhouette wrapper: content rect widened by one corner radius per side
    // (1px overlaps eat the seams) and extended 1px down to tuck under the
    // dock's AA-softened top edge. Rounded to whole pixels — an FBO at
    // fractional offsets shimmers on swap.
    Item {
        id: previewShapes

        layer.enabled: true
        layer.smooth: true
        x: Math.round(root.contentX - root.cornerRadius + 1)
        y: Math.round(root.contentY + 1)
        width: root.contentWidth + 2 * root.cornerRadius - 2
        height: root.contentHeight + 1

        // Body: content width — inset one corner radius per side so the
        // concave wedges flank its bottom corners instead of painting over
        // them. Rounded top, square bottom merging into the dock.
        ClippingRectangle {
            x: root.cornerRadius - 1
            width: parent.width - 2 * root.cornerRadius + 2
            height: parent.height
            antialiasing: true
            color: Theming.surfaceContainer
            topLeftRadius: Theming.radiusLg
            topRightRadius: Theming.radiusLg
            bottomLeftRadius: 0
            bottomRightRadius: 0
        }

        // Left concave corner connecting to the dock
        RoundCorner {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            implicitSize: root.cornerRadius
            corner: RoundCorner.CornerEnum.BottomRight
            color: Theming.surfaceContainer
        }

        // Right concave corner connecting to the dock
        RoundCorner {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            implicitSize: root.cornerRadius
            corner: RoundCorner.CornerEnum.BottomLeft
            color: Theming.surfaceContainer
        }
    }
}
