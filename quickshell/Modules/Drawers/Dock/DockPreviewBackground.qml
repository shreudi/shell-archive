pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Background card of the dock hover preview: a detached rounded card hosted on
// the shared shell background layer, so the one shell-wide fade covers it too.
Item {
    id: root

    property var drawers: null

    readonly property bool previewVisible: drawers ? drawers.previewBgVisible : false
    readonly property real contentX: drawers ? drawers.previewBgX : 0
    readonly property real contentY: drawers ? drawers.previewBgY : 0
    readonly property real contentWidth: drawers ? drawers.previewBgWidth : 0
    readonly property real contentHeight: drawers ? drawers.previewBgHeight : 0
    readonly property real floatOffsetY: drawers ? drawers.previewFloatOffsetY : 0

    anchors.fill: parent
    visible: root.previewVisible

    // Floating-mode card matching BarPopoutFloatCards
    Rectangle {
        x: Math.round(root.contentX)
        y: Math.round(root.contentY)
        width: root.contentWidth
        height: root.contentHeight
        radius: MatusConfig.dock.floatRadius
        color: Theming.surface

        transform: Translate {
            y: root.floatOffsetY
        }

        MatusShellShadow {}
    }
}
