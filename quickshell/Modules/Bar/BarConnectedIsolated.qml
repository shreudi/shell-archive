pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Connected isolated background: three islands flush to the frame ring (M3-hug).
// Faded once by the shellBackground layer — no per-container fade.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property real frameThickness: 0

    // --- Geometry Mappings (temporary; Phase 3 split of BarBackground) ---
    readonly property bool isBottom: bar && bar.isBottom
    readonly property bool isVertical: bar && bar.isVertical
    readonly property bool isLeftBar: bar && bar.isLeftBar
    readonly property bool isRightBar: bar && bar.isRightBar
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize

    anchors.fill: parent

    transform: Translate {
        x: isVertical ? 0 : barOffsetX
        y: isVertical ? barOffsetY : 0
    }

    // Top island (left section)
    Item {
        id: leftIslandClip

        visible: bar ? bar.hasLeftSection : false
        x: isVertical ? (isLeftBar ? 0 : (parent.width - width)) : 0
        y: isVertical ? (barInset + (bar ? bar.islandSideMargin : 0)) : (!isBottom ? 0 : (parent.height - height))
        width: isVertical ? ((barContentHeight + cornerSize + 2) * barRevealProgress) : parent.width
        height: isVertical ? ((bar ? bar.leftIslandHeight : 0) + cornerSize) : ((barContentHeight + cornerSize + 2) * barRevealProgress)
        clip: true

        MatusConcavedRect {
            x: isVertical ? (isLeftBar ? 0 : (parent.width - width)) : (barInset + (bar ? bar.islandSideMargin : 0))
            y: isVertical ? 0 : (!isBottom ? 0 : (parent.height - height))
            width: isVertical ? (barContentHeight + cornerSize) : ((bar ? bar.leftIslandWidth : 0) + cornerSize)
            height: isVertical ? parent.height : barContentHeight
            color: Theming.connectedSurface
            connectTop: isVertical ? false : !isBottom
            connectBottom: isVertical ? false : isBottom
            connectLeft: isVertical ? isLeftBar : true
            connectRight: isVertical ? isRightBar : true
            bodyX: isVertical ? (isLeftBar ? 0 : cornerSize) : 0
            bodyY: 0
            bodyWidth: width - cornerSize
            bodyHeight: isVertical ? (height - cornerSize) : height
            topLeftRadius: isVertical ? (isRightBar ? cornerSize : 0) : 0
            topRightRadius: isVertical ? 0 : (isBottom ? cornerSize : 0)
            bottomLeftRadius: isVertical ? (isRightBar ? cornerSize : 0) : 0
            bottomRightRadius: isVertical ? (isLeftBar ? cornerSize : 0) : (!isBottom ? cornerSize : 0)
            fillets: cornerSize <= 0 ? [] : (isVertical ? [
                    {
                        "x": isLeftBar ? (frameThickness - 1) : (width - frameThickness - cornerSize + 1),
                        "y": height - cornerSize,
                        "size": cornerSize,
                        "corner": isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": isLeftBar ? (width - cornerSize) : 0,
                        "y": 0,
                        "size": cornerSize,
                        "corner": isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                    }
                ] : (!isBottom ? [
                        {
                            "x": width - cornerSize,
                            "y": frameThickness - 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        },
                        {
                            "x": 0,
                            "y": height,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        }
                    ] : [
                        {
                            "x": width - cornerSize,
                            "y": height - frameThickness - cornerSize + 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        },
                        {
                            "x": 0,
                            "y": -cornerSize,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        }
                    ]))
        }
    }

    // Middle island
    Item {
        id: middleIslandClip

        visible: bar ? bar.hasMiddleSection : false
        x: isVertical ? (isLeftBar ? 0 : (parent.width - width)) : 0
        y: isVertical ? ((parent.height - height) / 2) : (!isBottom ? 0 : (parent.height - height))
        width: isVertical ? ((barContentHeight + cornerSize + 2) * barRevealProgress) : parent.width
        height: isVertical ? ((bar ? bar.middleIslandHeight : 0) + 2 * cornerSize) : ((barContentHeight + cornerSize + 2) * barRevealProgress)
        clip: true

        MatusConcavedRect {
            x: isVertical ? (isLeftBar ? 0 : (parent.width - width)) : ((parent.width - width) / 2)
            y: isVertical ? 0 : (!isBottom ? 0 : (parent.height - height))
            width: isVertical ? (barContentHeight + 2 * cornerSize) : ((bar ? bar.middleIslandWidth : 0) + 2 * cornerSize)
            height: isVertical ? parent.height : barContentHeight
            color: Theming.connectedSurface
            connectTop: isVertical ? false : !isBottom
            connectBottom: isVertical ? false : isBottom
            connectLeft: isVertical ? isLeftBar : true
            connectRight: isVertical ? isRightBar : true
            bodyX: isVertical ? (isLeftBar ? 0 : cornerSize) : cornerSize
            bodyY: isVertical ? cornerSize : 0
            bodyWidth: width - 2 * cornerSize
            bodyHeight: isVertical ? (height - 2 * cornerSize) : height
            topLeftRadius: isVertical ? (isRightBar ? cornerSize : 0) : (isBottom ? cornerSize : 0)
            topRightRadius: isVertical ? (isLeftBar ? cornerSize : 0) : (isBottom ? cornerSize : 0)
            bottomLeftRadius: isVertical ? (isRightBar ? cornerSize : 0) : (!isBottom ? cornerSize : 0)
            bottomRightRadius: isVertical ? (isLeftBar ? cornerSize : 0) : (!isBottom ? cornerSize : 0)
            fillets: cornerSize <= 0 ? [] : (isVertical ? [
                    {
                        "x": isLeftBar ? (frameThickness - 1) : (width - frameThickness - cornerSize + 1),
                        "y": 0,
                        "size": cornerSize,
                        "corner": isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": isLeftBar ? (frameThickness - 1) : (width - frameThickness - cornerSize + 1),
                        "y": height - cornerSize,
                        "size": cornerSize,
                        "corner": isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                    }
                ] : (!isBottom ? [
                        {
                            "x": 0,
                            "y": frameThickness - 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        },
                        {
                            "x": width - cornerSize,
                            "y": frameThickness - 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        }
                    ] : [
                        {
                            "x": 0,
                            "y": height - frameThickness - cornerSize + 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": width - cornerSize,
                            "y": height - frameThickness - cornerSize + 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        }
                    ]))
        }
    }

    // Bottom island (right section)
    Item {
        id: rightIslandClip

        visible: bar ? bar.hasRightSection : false
        x: isVertical ? (isLeftBar ? 0 : (parent.width - width)) : 0
        y: isVertical ? (parent.height - height - (barInset + (bar ? bar.islandSideMargin : 0))) : (!isBottom ? 0 : (parent.height - height))
        width: isVertical ? ((barContentHeight + cornerSize + 2) * barRevealProgress) : parent.width
        height: isVertical ? ((bar ? bar.rightIslandHeight : 0) + cornerSize) : ((barContentHeight + cornerSize + 2) * barRevealProgress)
        clip: true

        MatusConcavedRect {
            x: isVertical ? (isLeftBar ? 0 : (parent.width - width)) : (parent.width - width - (barInset + (bar ? bar.islandSideMargin : 0)))
            y: isVertical ? 0 : (!isBottom ? 0 : (parent.height - height))
            width: isVertical ? (barContentHeight + cornerSize) : ((bar ? bar.rightIslandWidth : 0) + cornerSize)
            height: isVertical ? parent.height : barContentHeight
            color: Theming.connectedSurface
            connectTop: isVertical ? false : !isBottom
            connectBottom: isVertical ? false : isBottom
            connectLeft: isVertical ? isLeftBar : true
            connectRight: isVertical ? isRightBar : true
            bodyX: isVertical ? (isLeftBar ? 0 : cornerSize) : cornerSize
            bodyY: isVertical ? cornerSize : 0
            bodyWidth: width - cornerSize
            bodyHeight: isVertical ? (height - cornerSize) : height
            topLeftRadius: isVertical ? (isRightBar ? cornerSize : 0) : (isBottom ? cornerSize : 0)
            topRightRadius: isVertical ? (isLeftBar ? cornerSize : 0) : 0
            bottomLeftRadius: isVertical ? (isRightBar ? cornerSize : 0) : (!isBottom ? cornerSize : 0)
            bottomRightRadius: 0
            fillets: cornerSize <= 0 ? [] : (isVertical ? [
                    {
                        "x": isLeftBar ? (frameThickness - 1) : (width - frameThickness - cornerSize + 1),
                        "y": 0,
                        "size": cornerSize,
                        "corner": isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": isLeftBar ? (width - cornerSize) : 0,
                        "y": height - cornerSize,
                        "size": cornerSize,
                        "corner": isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                    }
                ] : (!isBottom ? [
                        {
                            "x": 0,
                            "y": frameThickness - 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        },
                        {
                            "x": width - cornerSize,
                            "y": height,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        }
                    ] : [
                        {
                            "x": 0,
                            "y": height - frameThickness - cornerSize + 1,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": width - cornerSize,
                            "y": -cornerSize,
                            "size": cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        }
                    ]))
        }
    }
}
