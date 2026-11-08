pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Isolated float background: independent floating islands for left, middle,
// right sections. Opacity owned by caller.
Item {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Along-Across Geometry ---
    // Start/middle/end islands share one across edge; along the bar they sit
    // at the side margin, centered, or flush to the far side margin.
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.orientation === 1 : false
    readonly property real windowAlong: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real sideMargin: bar && bar.geometry ? (bar.geometry.frameInset + bar.geometry.islandSideMargin) : 0
    readonly property real leftAlongSize: bar ? (root.isVertical ? bar.leftIslandHeight : bar.leftIslandWidth) : 0
    readonly property real middleAlongSize: bar ? (root.isVertical ? bar.middleIslandHeight : bar.middleIslandWidth) : 0
    readonly property real rightAlongSize: bar ? (root.isVertical ? bar.rightIslandHeight : bar.rightIslandWidth) : 0
    readonly property var leftRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.sideMargin,
        acrossPos: bar.geometry.startPos,
        alongSize: root.leftAlongSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var middleRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: (root.windowAlong - root.middleAlongSize) / 2,
        acrossPos: bar.geometry.startPos,
        alongSize: root.middleAlongSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var rightRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.windowAlong - root.rightAlongSize - root.sideMargin,
        acrossPos: bar.geometry.startPos,
        alongSize: root.rightAlongSize,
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

    anchors.fill: parent

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    // Top island (left section)
    Rectangle {
        id: leftIslandBg

        visible: bar ? bar.hasLeftSection : false
        x: root.leftRect.x
        y: root.leftRect.y
        width: root.leftRect.width
        height: root.leftRect.height
        radius: MatusConfig.bar.floatRadius
        color: Theming.surface
    }

    // Middle island
    Rectangle {
        id: middleIslandBg

        visible: bar ? bar.hasMiddleSection : false
        x: root.middleRect.x
        y: root.middleRect.y
        width: root.middleRect.width
        height: root.middleRect.height
        radius: MatusConfig.bar.floatRadius
        color: Theming.surface
    }

    // Bottom island (right section)
    Rectangle {
        id: rightIslandBg

        visible: bar ? bar.hasRightSection : false
        x: root.rightRect.x
        y: root.rightRect.y
        width: root.rightRect.width
        height: root.rightRect.height
        radius: MatusConfig.bar.floatRadius
        color: Theming.surface
    }
}
