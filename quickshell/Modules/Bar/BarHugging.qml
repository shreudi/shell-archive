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
    // Hugging spans inset-to-inset along the bar and sits one frame inset
    // across it. Mirrors BarGeometry.Orientation.Vertical.
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.orientation === 1 : false
    readonly property real windowAcross: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowWidth : bar.geometry.windowHeight) : 0
    readonly property real acrossPos: bar && bar.geometry ? (bar.geometry.edge === 0 ? bar.geometry.frameInset : (root.windowAcross - bar.geometry.thickness - bar.geometry.frameInset)) : 0
    readonly property var hugRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: bar.geometry.frameInset,
        acrossPos: root.acrossPos,
        alongSize: bar.geometry.length,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property real alongOffset: bar ? (root.isVertical ? bar.orientationOffsetY : bar.orientationOffsetX) : 0
    readonly property real acrossOffset: bar ? (root.isVertical ? (bar.revealTranslateX + bar.orientationOffsetX) : bar.revealTranslateY) : 0
    readonly property var offsetDelta: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.alongOffset,
        acrossPos: root.acrossOffset,
        alongSize: 0,
        acrossSize: 0
    }) : Qt.rect(0, 0, 0, 0)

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
