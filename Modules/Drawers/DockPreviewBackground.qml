pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Background card of the dock hover preview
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
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    // Silhouette wrapper: content rect widened by one corner radius per side
    // and extended 1px down to tuck under so they look properly connected.
    // The dock's AA softening is 1px.
    Item {
        id: previewShapes

        layer.enabled: true
        layer.smooth: true
        x: Math.round(root.contentX - root.cornerRadius + 1)
        y: Math.round(root.contentY + 1)
        width: root.contentWidth + 2 * root.cornerRadius - 2
        height: root.contentHeight + 1

        // One SDF silhouette: rounded-top body flaring into the dock via
        // bottom concave fillets.
        MatusHugCard {
            anchors.fill: parent
            color: Theming.surface
            connectBottom: true
            bodyX: root.cornerRadius
            bodyWidth: width - 2 * root.cornerRadius
            topLeftRadius: Theming.radiusLg
            topRightRadius: Theming.radiusLg
            fillets: [
                {
                    "x": 0,
                    "y": parent.height - root.cornerRadius,
                    "size": root.cornerRadius,
                    "corner": RoundCorner.CornerEnum.BottomRight
                },
                {
                    "x": parent.width - root.cornerRadius,
                    "y": parent.height - root.cornerRadius,
                    "size": root.cornerRadius,
                    "corner": RoundCorner.CornerEnum.BottomLeft
                }
            ]
        }
    }
}
