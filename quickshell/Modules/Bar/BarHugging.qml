pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Hugging background: full-height strip fused into the frame ring.
// Faded once by the shellBackground layer — no per-container fade.
Item {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Along-Across Geometry ---
    // Reuses BarGeometry.barRect so background and content share one rect.
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.orientation === 1 : false
    readonly property var hugRect: bar && bar.geometry ? bar.geometry.barRect : Qt.rect(0, 0, 0, 0)
    readonly property real alongOffset: bar ? (root.isVertical ? bar.state.orientationOffsetY : bar.state.orientationOffsetX) : 0
    readonly property real acrossOffset: bar ? (root.isVertical ? bar.state.revealTranslateX : bar.state.revealTranslateY) : 0
    readonly property var offsetDelta: bar && bar.geometry ? bar.geometry.offsetDelta(root.alongOffset, root.acrossOffset) : Qt.rect(0, 0, 0, 0)

    x: root.hugRect.x
    y: root.hugRect.y
    width: root.hugRect.width
    height: root.hugRect.height

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    // Fused frame strip; caller owns the single connected fade.
    Rectangle {
        anchors.fill: parent
        color: Theming.connectedSurface
    }
}
