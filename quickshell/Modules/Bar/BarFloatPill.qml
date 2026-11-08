pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Float free background: centered floating capsule. Opacity owned by caller.
Item {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Along-Across Geometry ---
    // barRect already projects startPos + centered length; the offsets split
    // into along (orientation flip) and across (reveal hide distance).
    readonly property var pillRect: bar && bar.geometry ? bar.geometry.barRect : Qt.rect(0, 0, 0, 0)
    // Mirrors BarGeometry.Orientation.Vertical
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.orientation === 1 : false
    readonly property real alongOffset: bar ? (root.isVertical ? bar.orientationOffsetY : bar.orientationOffsetX) : 0
    readonly property real acrossOffset: bar ? (root.isVertical ? (bar.revealTranslateX + bar.orientationOffsetX) : bar.revealTranslateY) : 0
    readonly property var offsetDelta: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.alongOffset,
        acrossPos: root.acrossOffset,
        alongSize: 0,
        acrossSize: 0
    }) : Qt.rect(0, 0, 0, 0)

    x: root.pillRect.x
    y: root.pillRect.y
    width: root.pillRect.width
    height: root.pillRect.height

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    // Sealed capsule; caller owns the float fade.
    Rectangle {
        anchors.fill: parent
        radius: MatusConfig.bar.floatRadius
        color: Theming.surface
    }
}
