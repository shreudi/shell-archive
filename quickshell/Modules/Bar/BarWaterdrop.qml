pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Waterdrop background: centered pill merging into the frame ring.
// Faded once by the shellBackground layer — fading here double-blends the
// connect bleeds into dark 1px junction seams.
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
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barLength: bar ? bar.barLength : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1

    anchors.fill: parent

    transform: Translate {
        x: isVertical ? 0 : barOffsetX
        y: isVertical ? barOffsetY : 0
    }

    Item {
        id: waterdropBarClip

        readonly property real cornerSize: MatusConfig.bar.roundCornerSize
        readonly property real pillWidth: root.isVertical ? root.barLength + 2 : root.barWidth + 2

        width: root.isVertical ? ((root.barContentHeight + cornerSize) * root.barRevealProgress) : (pillWidth + 2 * cornerSize)
        // add cornerSize padding so bottom/top rounded corners aren't clipped by FBO boundaries when fully revealed
        height: root.isVertical ? (pillWidth + 2 * cornerSize) : ((root.barContentHeight + cornerSize) * root.barRevealProgress)
        x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : ((parent.width - width) / 2)
        y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? 0 : (parent.height - height))
        // same as drawer use clipping to hide it
        clip: true

        // Full concaved card pinned at the edge of the animated clip —
        // the shape never moves. The clipping hides it when hiding.
        MatusConcavedRect {
            x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : 0
            y: root.isVertical ? 0 : (!root.isBottom ? 0 : (parent.height - height))
            width: root.isVertical ? root.barContentHeight : parent.width
            height: root.isVertical ? parent.height : root.barContentHeight
            color: Theming.connectedSurface
            connectTop: root.isVertical ? false : !root.isBottom
            connectBottom: root.isVertical ? false : root.isBottom
            connectLeft: root.isVertical ? root.isLeftBar : true
            connectRight: root.isVertical ? root.isRightBar : true
            bodyX: root.isVertical ? 0 : waterdropBarClip.cornerSize
            bodyY: root.isVertical ? waterdropBarClip.cornerSize : 0
            bodyWidth: root.isVertical ? width : (width - 2 * waterdropBarClip.cornerSize)
            bodyHeight: root.isVertical ? (height - 2 * waterdropBarClip.cornerSize) : height
            bottomLeftRadius: root.isVertical ? (root.isRightBar ? waterdropBarClip.cornerSize : 0) : (!root.isBottom ? waterdropBarClip.cornerSize : 0)
            bottomRightRadius: root.isVertical ? (root.isLeftBar ? waterdropBarClip.cornerSize : 0) : (!root.isBottom ? waterdropBarClip.cornerSize : 0)
            topLeftRadius: root.isVertical ? (root.isRightBar ? waterdropBarClip.cornerSize : 0) : (root.isBottom ? waterdropBarClip.cornerSize : 0)
            topRightRadius: root.isVertical ? (root.isLeftBar ? waterdropBarClip.cornerSize : 0) : (root.isBottom ? waterdropBarClip.cornerSize : 0)
            fillets: {
                if (waterdropBarClip.cornerSize <= 0)
                    return []
                if (root.isVertical) {
                    const r = waterdropBarClip.cornerSize
                    const t = root.frameThickness
                    const fx = root.isLeftBar ? (t - 1) : (width - t - r + 1)
                    return [
                        {
                            "x": fx,
                            "y": 0,
                            "size": r,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": fx,
                            "y": height - r,
                            "size": r,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        }
                    ]
                }
                return !root.isBottom ? [
                    {
                        "x": 0,
                        "y": root.frameThickness - 1,
                        "size": waterdropBarClip.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - waterdropBarClip.cornerSize,
                        "y": root.frameThickness - 1,
                        "size": waterdropBarClip.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ] : [
                    {
                        "x": 0,
                        "y": height - root.frameThickness - waterdropBarClip.cornerSize + 1,
                        "size": waterdropBarClip.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": width - waterdropBarClip.cornerSize,
                        "y": height - root.frameThickness - waterdropBarClip.cornerSize + 1,
                        "size": waterdropBarClip.cornerSize,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ]
            }
        }
    }
}
