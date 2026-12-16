pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations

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

    anchors.fill: parent
    visible: opacity > 0.01
    opacity: root.previewVisible ? 1 : 0

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    // Plain rounded rectangle at the exact content rect
    Rectangle {
        x: Math.round(root.contentX)
        y: Math.round(root.contentY)
        width: root.contentWidth
        height: root.contentHeight
        radius: MatusConfig.dock.floatRadius
        color: Theming.surface
        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }
    }
}
