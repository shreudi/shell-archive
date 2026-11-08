pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Isolated float background: independent floating islands for left, middle,
// right sections. Opacity owned by caller.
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
    readonly property real barContentWidth: bar ? bar.contentWidth : 0
    readonly property real barTopPad: bar ? (isBottom ? bar.bottomPad : bar.topPad) : 0
    readonly property real barSidePad: bar ? (isLeftBar ? bar.leftPad : bar.rightPad) : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property real barTranslateX: bar ? bar.revealTranslateX : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0
    readonly property color barColor: Theming.surface

    anchors.fill: parent

    transform: Translate {
        x: isVertical ? (barTranslateX + barOffsetX) : barOffsetX
        y: isVertical ? barOffsetY : barTranslateY
    }

    // Top island (left section)
    Rectangle {
        id: leftIslandBg

        visible: bar ? bar.hasLeftSection : false
        x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : (root.barInset + (bar ? bar.islandSideMargin : 0))
        y: root.isVertical ? (root.barInset + (bar ? bar.islandSideMargin : 0)) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
        width: root.isVertical ? root.barContentWidth : (bar ? bar.leftIslandWidth : 0)
        height: root.isVertical ? (bar ? bar.leftIslandHeight : 0) : root.barContentHeight
        radius: MatusConfig.bar.floatRadius
        color: root.barColor
    }

    // Middle island
    Rectangle {
        id: middleIslandBg

        visible: bar ? bar.hasMiddleSection : false
        x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : ((parent.width - width) / 2)
        y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
        width: root.isVertical ? root.barContentWidth : (bar ? bar.middleIslandWidth : 0)
        height: root.isVertical ? (bar ? bar.middleIslandHeight : 0) : root.barContentHeight
        radius: MatusConfig.bar.floatRadius
        color: root.barColor
    }

    // Bottom island (right section)
    Rectangle {
        id: rightIslandBg

        visible: bar ? bar.hasRightSection : false
        x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : (parent.width - width - (root.barInset + (bar ? bar.islandSideMargin : 0)))
        y: root.isVertical ? (parent.height - height - (root.barInset + (bar ? bar.islandSideMargin : 0))) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
        width: root.isVertical ? root.barContentWidth : (bar ? bar.rightIslandWidth : 0)
        height: root.isVertical ? (bar ? bar.rightIslandHeight : 0) : root.barContentHeight
        radius: MatusConfig.bar.floatRadius
        color: root.barColor
    }
}
