pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Float free background: centered floating capsule. Opacity owned by caller.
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
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barLength: bar ? bar.barLength : 0
    readonly property real barContentWidth: bar ? bar.contentWidth : 0
    readonly property real barTopPad: bar ? (isBottom ? bar.bottomPad : bar.topPad) : 0
    readonly property real barSidePad: bar ? (isLeftBar ? bar.leftPad : bar.rightPad) : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property real barTranslateX: bar ? bar.revealTranslateX : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0
    readonly property color barColor: Theming.surface

    x: isVertical ? (isLeftBar ? (barInset + barSidePad) : (parent.width - width - (barInset + barSidePad))) : ((parent.width - width) / 2)
    y: isVertical ? ((parent.height - height) / 2) : (!isBottom ? (barInset + barTopPad) : (parent.height - height - (barInset + barTopPad)))
    width: isVertical ? barContentWidth : barWidth
    height: isVertical ? barLength : barContentHeight

    transform: Translate {
        x: isVertical ? (barTranslateX + barOffsetX) : barOffsetX
        y: isVertical ? barOffsetY : barTranslateY
    }

    Rectangle {
        anchors.fill: parent
        radius: MatusConfig.bar.floatRadius
        color: root.barColor
    }
}
