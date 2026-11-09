pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Float free background: centered floating capsule. Opacity owned by caller.
Item {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Along-Across Geometry ---
    // barRect already projects startPos + centered length; the offset is BarState's centralized axis swap.
    readonly property var pillRect: bar && bar.geometry ? bar.geometry.barRect : Qt.rect(0, 0, 0, 0)
    readonly property var offsetDelta: bar && bar.state ? bar.state.offsetDelta : Qt.rect(0, 0, 0, 0)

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
