pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar

// Connected isolated background: three islands flush to the frame ring (M3-hug).
// Faded once by the shellBackground layer — no per-container fade.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property real frameThickness: 0

    // --- Along-Across Geometry ---
    // Each island clip melts out across the bezel while its along length is
    // fixed; cards are pinned inside. Mirrors BarGeometry.Orientation.Vertical.
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.isVertical : (MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right")
    readonly property bool isStartEdge: bar && bar.geometry ? (bar.geometry.edge === BarGeometry.Edge.Start) : !(MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right")
    readonly property real windowAlong: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real windowAcross: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowWidth : bar.geometry.windowHeight) : 0
    readonly property real sideMargin: bar && bar.geometry ? (bar.geometry.frameInset + bar.geometry.sectionIslandSideMargin) : 0
    readonly property real barRevealProgress: bar ? bar.state.revealProgress : 1
    readonly property real leftAlongSize: bar ? (root.isVertical ? bar.leftSectionIslandHeight : bar.leftSectionIslandWidth) : 0
    readonly property real middleAlongSize: bar ? (root.isVertical ? bar.middleSectionIslandHeight : bar.middleSectionIslandWidth) : 0
    readonly property real rightAlongSize: bar ? (root.isVertical ? bar.rightSectionIslandHeight : bar.rightSectionIslandWidth) : 0
    readonly property real clipAcrossSize: bar && bar.geometry ? ((bar.geometry.thickness + root.cornerSize + 2) * root.barRevealProgress) : 0
    readonly property real leftClipAlongSize: bar && bar.geometry ? (root.isVertical ? (root.leftAlongSize + root.cornerSize) : root.windowAlong) : 0
    readonly property real middleClipAlongSize: bar && bar.geometry ? (root.isVertical ? (root.middleAlongSize + 2 * root.cornerSize) : root.windowAlong) : 0
    readonly property real rightClipAlongSize: bar && bar.geometry ? (root.isVertical ? (root.rightAlongSize + root.cornerSize) : root.windowAlong) : 0
    readonly property var leftClipRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.isVertical ? root.sideMargin : 0,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.clipAcrossSize),
        alongSize: root.leftClipAlongSize,
        acrossSize: root.clipAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var middleClipRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.isVertical ? ((root.windowAlong - root.middleClipAlongSize) / 2) : 0,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.clipAcrossSize),
        alongSize: root.middleClipAlongSize,
        acrossSize: root.clipAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var rightClipRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.isVertical ? (root.windowAlong - root.rightClipAlongSize - root.sideMargin) : 0,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.clipAcrossSize),
        alongSize: root.rightClipAlongSize,
        acrossSize: root.clipAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var leftCardRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.isVertical ? 0 : root.sideMargin,
        acrossPos: root.isStartEdge ? 0 : (root.clipAcrossSize - (root.isVertical ? (bar.geometry.thickness + root.cornerSize) : bar.geometry.thickness)),
        alongSize: root.leftAlongSize + root.cornerSize,
        acrossSize: root.isVertical ? (bar.geometry.thickness + root.cornerSize) : bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var middleCardRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.isVertical ? 0 : ((root.middleClipAlongSize - (root.middleAlongSize + 2 * root.cornerSize)) / 2),
        acrossPos: root.isStartEdge ? 0 : (root.clipAcrossSize - (root.isVertical ? (bar.geometry.thickness + 2 * root.cornerSize) : bar.geometry.thickness)),
        alongSize: root.middleAlongSize + 2 * root.cornerSize,
        acrossSize: root.isVertical ? (bar.geometry.thickness + 2 * root.cornerSize) : bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var rightCardRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.isVertical ? 0 : (root.rightClipAlongSize - (root.rightAlongSize + root.cornerSize) - root.sideMargin),
        acrossPos: root.isStartEdge ? 0 : (root.clipAcrossSize - (root.isVertical ? (bar.geometry.thickness + root.cornerSize) : bar.geometry.thickness)),
        alongSize: root.rightAlongSize + root.cornerSize,
        acrossSize: root.isVertical ? (bar.geometry.thickness + root.cornerSize) : bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property real bodyAcrossPos: root.isVertical && !root.isStartEdge ? root.cornerSize : 0
    readonly property real middleBodyAcrossPos: root.isVertical && !root.isStartEdge ? 2 * root.cornerSize : 0
    readonly property var leftBodyRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: 0,
        acrossPos: root.bodyAcrossPos,
        alongSize: root.leftAlongSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var middleBodyRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.cornerSize,
        acrossPos: root.middleBodyAcrossPos,
        alongSize: root.middleAlongSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var rightBodyRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.cornerSize,
        acrossPos: root.bodyAcrossPos,
        alongSize: root.rightAlongSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var offsetDelta: bar && bar.geometry ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

    anchors.fill: parent

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    // Top island (left section)
    IslandClip {
        visible: bar ? bar.hasLeftSection : false
        clipRect: root.leftClipRect
        cardRect: root.leftCardRect
        bodyRect: root.leftBodyRect
        topLeftRadius: 0
        topRightRadius: !root.isVertical && !root.isStartEdge ? root.cornerSize : 0
        bottomLeftRadius: root.isVertical && !root.isStartEdge ? root.cornerSize : 0
        bottomRightRadius: root.isStartEdge ? root.cornerSize : 0
        islandFillets: root.cornerSize <= 0 ? [] : (root.isVertical ? [
                {
                    "x": root.isStartEdge ? (root.frameThickness - 1) : (root.leftCardRect.width - root.frameThickness - root.cornerSize + 1),
                    "y": root.leftCardRect.height - root.cornerSize,
                    "size": root.cornerSize,
                    "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                },
                {
                    "x": root.isStartEdge ? (root.leftCardRect.width - root.cornerSize) : 0,
                    "y": 0,
                    "size": root.cornerSize,
                    "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                }
            ] : (root.isStartEdge ? [
                    {
                        "x": root.leftCardRect.width - root.cornerSize,
                        "y": root.frameThickness - 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    },
                    {
                        "x": 0,
                        "y": root.leftCardRect.height,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ] : [
                    {
                        "x": root.leftCardRect.width - root.cornerSize,
                        "y": root.leftCardRect.height - root.frameThickness - root.cornerSize + 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    },
                    {
                        "x": 0,
                        "y": -root.cornerSize,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ]))
    }

    // Middle island
    IslandClip {
        visible: bar ? bar.hasMiddleSection : false
        clipRect: root.middleClipRect
        cardRect: root.middleCardRect
        bodyRect: root.middleBodyRect
        topLeftRadius: !root.isStartEdge ? root.cornerSize : 0
        topRightRadius: root.isVertical ? (root.isStartEdge ? root.cornerSize : 0) : (!root.isStartEdge ? root.cornerSize : 0)
        bottomLeftRadius: root.isVertical ? (!root.isStartEdge ? root.cornerSize : 0) : (root.isStartEdge ? root.cornerSize : 0)
        bottomRightRadius: root.isStartEdge ? root.cornerSize : 0
        islandFillets: root.cornerSize <= 0 ? [] : (root.isVertical ? [
                {
                    "x": root.isStartEdge ? (root.frameThickness - 1) : (root.middleCardRect.width - root.frameThickness - root.cornerSize + 1),
                    "y": 0,
                    "size": root.cornerSize,
                    "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": root.isStartEdge ? (root.frameThickness - 1) : (root.middleCardRect.width - root.frameThickness - root.cornerSize + 1),
                    "y": root.middleCardRect.height - root.cornerSize,
                    "size": root.cornerSize,
                    "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                }
            ] : (root.isStartEdge ? [
                    {
                        "x": 0,
                        "y": root.frameThickness - 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": root.middleCardRect.width - root.cornerSize,
                        "y": root.frameThickness - 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ] : [
                    {
                        "x": 0,
                        "y": root.middleCardRect.height - root.frameThickness - root.cornerSize + 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": root.middleCardRect.width - root.cornerSize,
                        "y": root.middleCardRect.height - root.frameThickness - root.cornerSize + 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ]))
    }

    // Bottom island (right section)
    IslandClip {
        visible: bar ? bar.hasRightSection : false
        clipRect: root.rightClipRect
        cardRect: root.rightCardRect
        bodyRect: root.rightBodyRect
        topLeftRadius: !root.isStartEdge ? root.cornerSize : 0
        topRightRadius: root.isVertical && root.isStartEdge ? root.cornerSize : 0
        bottomLeftRadius: root.isVertical ? 0 : (root.isStartEdge ? root.cornerSize : 0)
        bottomRightRadius: 0
        islandFillets: root.cornerSize <= 0 ? [] : (root.isVertical ? [
                {
                    "x": root.isStartEdge ? (root.frameThickness - 1) : (root.rightCardRect.width - root.frameThickness - root.cornerSize + 1),
                    "y": 0,
                    "size": root.cornerSize,
                    "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": root.isStartEdge ? (root.rightCardRect.width - root.cornerSize) : 0,
                    "y": root.rightCardRect.height - root.cornerSize,
                    "size": root.cornerSize,
                    "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                }
            ] : (root.isStartEdge ? [
                    {
                        "x": 0,
                        "y": root.frameThickness - 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": root.rightCardRect.width - root.cornerSize,
                        "y": root.rightCardRect.height,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    }
                ] : [
                    {
                        "x": 0,
                        "y": root.rightCardRect.height - root.frameThickness - root.cornerSize + 1,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": root.rightCardRect.width - root.cornerSize,
                        "y": -root.cornerSize,
                        "size": root.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    }
                ]))
    }

    component IslandClip: Item {
        id: islandClip

        property var clipRect: Qt.rect(0, 0, 0, 0)
        property var cardRect: Qt.rect(0, 0, 0, 0)
        property var bodyRect: Qt.rect(0, 0, 0, 0)
        property real topLeftRadius: 0
        property real topRightRadius: 0
        property real bottomLeftRadius: 0
        property real bottomRightRadius: 0
        property var islandFillets: []

        x: islandClip.clipRect.x
        y: islandClip.clipRect.y
        width: islandClip.clipRect.width
        height: islandClip.clipRect.height
        clip: true

        MatusConcavedRect {
            x: islandClip.cardRect.x
            y: islandClip.cardRect.y
            width: islandClip.cardRect.width
            height: islandClip.cardRect.height
            color: Theming.connectedSurface
            connectTop: !root.isVertical && root.isStartEdge
            connectBottom: !root.isVertical && !root.isStartEdge
            connectLeft: root.isVertical ? root.isStartEdge : true
            connectRight: root.isVertical ? !root.isStartEdge : true
            bodyX: islandClip.bodyRect.x
            bodyY: islandClip.bodyRect.y
            bodyWidth: islandClip.bodyRect.width
            bodyHeight: islandClip.bodyRect.height
            topLeftRadius: islandClip.topLeftRadius
            topRightRadius: islandClip.topRightRadius
            bottomLeftRadius: islandClip.bottomLeftRadius
            bottomRightRadius: islandClip.bottomRightRadius
            fillets: islandClip.islandFillets
        }
    }
}
