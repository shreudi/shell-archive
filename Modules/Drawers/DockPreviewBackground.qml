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
    // Float card when styled as float, or whenever the dock is a detached capsule the
    // connected silhouette (widened skirt + 1px tuck) can't fuse with
    readonly property bool isFloat: MatusConfig.dock.previewMode === "float" || MatusConfig.dock.mode === "float"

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

    // Floating card: plain rounded rectangle at the exact content rect
    Item {
        visible: root.isFloat
        x: Math.round(root.contentX)
        y: Math.round(root.contentY)
        width: root.contentWidth
        height: root.contentHeight

        Rectangle {
            anchors.fill: parent
            radius: MatusConfig.dock.floatRadius
            color: Theming.surface
        }
    }

    // Connected silhouette: content rect widened by one corner radius per side
    // and extended 1px down to tuck under so they look properly connected.
    // The dock's AA softening is 1px.
    Item {
        id: previewShapes

        visible: !root.isFloat
        x: Math.round(root.contentX - root.cornerRadius)
        y: Math.round(root.contentY + 1)
        width: root.contentWidth + 2 * root.cornerRadius
        height: root.contentHeight + 1

        // Connected-mode card (single Clipping Rect body + RoundCorners)
        MatusConcavedRect {
            anchors.fill: parent
            color: Theming.surface
            connectBottom: true
            connectLeft: true
            connectRight: true
            bodyX: root.cornerRadius
            bodyWidth: width - 2 * root.cornerRadius
            topLeftRadius: Theming.radiusLg
            topRightRadius: Theming.radiusLg
            fillets: [
                {
                    "x": 0,
                    "y": height - root.cornerRadius,
                    "size": root.cornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": width - root.cornerRadius,
                    "y": height - root.cornerRadius,
                    "size": root.cornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.BottomLeft
                }
            ]
        }
    }
}
