pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Hugging background: full-height strip fused into the frame ring.
// Faded once by the shellBackground layer — no per-container fade.
Item {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Geometry Mappings (temporary; Phase 3 split of BarBackground) ---
    readonly property bool isBottom: bar && bar.isBottom
    readonly property bool isVertical: bar && bar.isVertical
    readonly property bool isLeftBar: bar && bar.isLeftBar
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property real barTranslateX: bar ? bar.revealTranslateX : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0

    x: isVertical ? (isLeftBar ? barInset : (parent.width - width - barInset)) : barInset
    y: isVertical ? barInset : (!isBottom ? barInset : (parent.height - height - barInset))
    width: isVertical ? barContentHeight : (parent.width - 2 * barInset)
    height: isVertical ? (parent.height - 2 * barInset) : barContentHeight

    transform: Translate {
        x: isVertical ? (barTranslateX + barOffsetX) : barOffsetX
        y: isVertical ? barOffsetY : barTranslateY
    }

    Rectangle {
        anchors.fill: parent
        color: Theming.connectedSurface
    }
}
