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
    Item {
        id: leftIslandClip

        visible: bar ? bar.hasLeftSection : false
        x: root.leftClipRect.x
        y: root.leftClipRect.y
        width: root.leftClipRect.width
        height: root.leftClipRect.height
        clip: true

        MatusConcavedRect {
            x: root.leftCardRect.x
            y: root.leftCardRect.y
            width: root.leftCardRect.width
            height: root.leftCardRect.height
            color: Theming.connectedSurface
            connectTop: !root.isVertical && root.isStartEdge
            connectBottom: !root.isVertical && !root.isStartEdge
            connectLeft: root.isVertical ? root.isStartEdge : true
            connectRight: root.isVertical ? !root.isStartEdge : true
            bodyX: root.leftBodyRect.x
            bodyY: root.leftBodyRect.y
            bodyWidth: root.leftBodyRect.width
            bodyHeight: root.leftBodyRect.height
            topLeftRadius: 0
            topRightRadius: !root.isVertical && !root.isStartEdge ? root.cornerSize : 0
            bottomLeftRadius: root.isVertical && !root.isStartEdge ? root.cornerSize : 0
            bottomRightRadius: root.isStartEdge ? root.cornerSize : 0
            fillets: root.cornerSize <= 0 ? [] : (root.isVertical ? [
                    {
                        "x": root.isStartEdge ? (root.frameThickness - 1) : (width - root.frameThickness - root.cornerSize + 1),
                        "y": height - root.cornerSize,
                        "size": root.cornerSize,
                        "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": root.isStartEdge ? (width - root.cornerSize) : 0,
                        "y": 0,
                        "size": root.cornerSize,
                        "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                    }
                ] : (root.isStartEdge ? [
                        {
                            "x": width - root.cornerSize,
                            "y": root.frameThickness - 1,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        },
                        {
                            "x": 0,
                            "y": height,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        }
                    ] : [
                        {
                            "x": width - root.cornerSize,
                            "y": height - root.frameThickness - root.cornerSize + 1,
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
    }

    // Middle island
    Item {
        id: middleIslandClip

        visible: bar ? bar.hasMiddleSection : false
        x: root.middleClipRect.x
        y: root.middleClipRect.y
        width: root.middleClipRect.width
        height: root.middleClipRect.height
        clip: true

        MatusConcavedRect {
            x: root.middleCardRect.x
            y: root.middleCardRect.y
            width: root.middleCardRect.width
            height: root.middleCardRect.height
            color: Theming.connectedSurface
            connectTop: !root.isVertical && root.isStartEdge
            connectBottom: !root.isVertical && !root.isStartEdge
            connectLeft: root.isVertical ? root.isStartEdge : true
            connectRight: root.isVertical ? !root.isStartEdge : true
            bodyX: root.middleBodyRect.x
            bodyY: root.middleBodyRect.y
            bodyWidth: root.middleBodyRect.width
            bodyHeight: root.middleBodyRect.height
            topLeftRadius: !root.isStartEdge ? root.cornerSize : 0
            topRightRadius: root.isVertical ? (root.isStartEdge ? root.cornerSize : 0) : (!root.isStartEdge ? root.cornerSize : 0)
            bottomLeftRadius: root.isVertical ? (!root.isStartEdge ? root.cornerSize : 0) : (root.isStartEdge ? root.cornerSize : 0)
            bottomRightRadius: root.isStartEdge ? root.cornerSize : 0
            fillets: root.cornerSize <= 0 ? [] : (root.isVertical ? [
                    {
                        "x": root.isStartEdge ? (root.frameThickness - 1) : (width - root.frameThickness - root.cornerSize + 1),
                        "y": 0,
                        "size": root.cornerSize,
                        "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": root.isStartEdge ? (root.frameThickness - 1) : (width - root.frameThickness - root.cornerSize + 1),
                        "y": height - root.cornerSize,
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
                            "x": width - root.cornerSize,
                            "y": root.frameThickness - 1,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        }
                    ] : [
                        {
                            "x": 0,
                            "y": height - root.frameThickness - root.cornerSize + 1,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": width - root.cornerSize,
                            "y": height - root.frameThickness - root.cornerSize + 1,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        }
                    ]))
        }
    }

    // Bottom island (right section)
    Item {
        id: rightIslandClip

        visible: bar ? bar.hasRightSection : false
        x: root.rightClipRect.x
        y: root.rightClipRect.y
        width: root.rightClipRect.width
        height: root.rightClipRect.height
        clip: true

        MatusConcavedRect {
            x: root.rightCardRect.x
            y: root.rightCardRect.y
            width: root.rightCardRect.width
            height: root.rightCardRect.height
            color: Theming.connectedSurface
            connectTop: !root.isVertical && root.isStartEdge
            connectBottom: !root.isVertical && !root.isStartEdge
            connectLeft: root.isVertical ? root.isStartEdge : true
            connectRight: root.isVertical ? !root.isStartEdge : true
            bodyX: root.rightBodyRect.x
            bodyY: root.rightBodyRect.y
            bodyWidth: root.rightBodyRect.width
            bodyHeight: root.rightBodyRect.height
            topLeftRadius: !root.isStartEdge ? root.cornerSize : 0
            topRightRadius: root.isVertical && root.isStartEdge ? root.cornerSize : 0
            bottomLeftRadius: root.isVertical ? 0 : (root.isStartEdge ? root.cornerSize : 0)
            bottomRightRadius: 0
            fillets: root.cornerSize <= 0 ? [] : (root.isVertical ? [
                    {
                        "x": root.isStartEdge ? (root.frameThickness - 1) : (width - root.frameThickness - root.cornerSize + 1),
                        "y": 0,
                        "size": root.cornerSize,
                        "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": root.isStartEdge ? (width - root.cornerSize) : 0,
                        "y": height - root.cornerSize,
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
                            "x": width - root.cornerSize,
                            "y": height,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        }
                    ] : [
                        {
                            "x": 0,
                            "y": height - root.frameThickness - root.cornerSize + 1,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": width - root.cornerSize,
                            "y": -root.cornerSize,
                            "size": root.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        }
                    ]))
        }
    }
}
