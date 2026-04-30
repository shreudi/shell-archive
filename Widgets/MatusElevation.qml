pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Common

Item {
    id: root

    property var level: ({
        "blurPx": 12,
        "spreadPx": 0,
        "offsetY": 4,
        "opacity": 0.15
    })
    property string direction: "top"
    property real fallbackOffset: 4

    property color targetColor: Theme.surfaceContainer
    property real targetRadius: Theme.cornerRadius
    property color borderColor: "transparent"
    property real borderWidth: 0

    property bool shadowEnabled: true
    property real shadowBlurPx: level.blurPx !== undefined ? level.blurPx : 12
    property real shadowSpreadPx: level.spreadPx !== undefined ? level.spreadPx : 0
    property real shadowOffsetX: direction === "left" ? -fallbackOffset : (direction === "right" ? fallbackOffset : 0)
    property real shadowOffsetY: direction === "top" ? fallbackOffset : (direction === "bottom" ? -fallbackOffset : 0)
    property color shadowColor: Theme.shadow
    property real shadowOpacity: level.opacity !== undefined ? level.opacity : 0.15

    property alias sourceRect: sourceRect

    layer.enabled: shadowEnabled

    layer.effect: MultiEffect {
        autoPaddingEnabled: true
        shadowEnabled: true
        blurEnabled: false
        maskEnabled: false
        shadowBlur: Math.max(0, Math.min(1, root.shadowBlurPx / 32))
        shadowScale: 1 + (2 * root.shadowSpreadPx) / Math.max(1, Math.min(root.width, root.height))
        shadowHorizontalOffset: root.shadowOffsetX
        shadowVerticalOffset: root.shadowOffsetY
        shadowColor: root.shadowColor
        shadowOpacity: root.shadowOpacity
    }

    Rectangle {
        id: sourceRect
        anchors.fill: parent
        radius: root.targetRadius
        color: root.targetColor
        border.color: root.borderColor
        border.width: root.borderWidth
    }
}
