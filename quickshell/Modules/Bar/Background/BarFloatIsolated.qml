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
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.isVertical : (MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right")
    readonly property real windowAlong: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real sideMargin: bar && bar.geometry ? (bar.geometry.frameInset + bar.geometry.sectionIslandSideMargin) : 0
    readonly property real leftAlongSize: bar ? (root.isVertical ? bar.leftSectionIslandHeight : bar.leftSectionIslandWidth) : 0
    readonly property real middleAlongSize: bar ? (root.isVertical ? bar.middleSectionIslandHeight : bar.middleSectionIslandWidth) : 0
    readonly property real rightAlongSize: bar ? (root.isVertical ? bar.rightSectionIslandHeight : bar.rightSectionIslandWidth) : 0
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
    readonly property var offsetDelta: bar && bar.state ? bar.state.offsetDelta : Qt.rect(0, 0, 0, 0)
    readonly property var islandRects: [
        {
            rect: root.leftRect,
            visible: bar ? bar.hasLeftSection : false
        },
        {
            rect: root.middleRect,
            visible: bar ? bar.hasMiddleSection : false
        },
        {
            rect: root.rightRect,
            visible: bar ? bar.hasRightSection : false
        }
    ]

    anchors.fill: parent

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    // Floating islands (left, middle, right sections)
    Repeater {
        model: root.islandRects

        Rectangle {
            required property var modelData

            visible: modelData.visible
            x: modelData.rect.x
            y: modelData.rect.y
            width: modelData.rect.width
            height: modelData.rect.height
            radius: MatusConfig.bar.floatRadius
            color: Theming.surface
        }
    }
}
