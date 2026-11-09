pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar

// Waterdrop background: centered pill merging into the frame ring.
// Faded once by the shellBackground layer — fading here double-blends the
// connect bleeds into dark 1px junction seams.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property real frameThickness: 0

    // --- Along-Across Geometry ---
    // The clip is flush to the bezel and melts out across the bar; the card
    // is pinned inside it. Mirrors BarGeometry.Orientation.Vertical.
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property bool isVertical: bar && bar.geometry ? bar.geometry.isVertical : (MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right")
    readonly property bool isStartEdge: bar && bar.geometry ? (bar.geometry.edge === BarGeometry.Edge.Start) : !(MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right")
    readonly property real windowAlong: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real windowAcross: bar && bar.geometry ? (root.isVertical ? bar.geometry.windowWidth : bar.geometry.windowHeight) : 0
    readonly property real barRevealProgress: bar ? bar.state.revealProgress : 1
    readonly property real clipAlongSize: bar && bar.geometry ? (bar.geometry.length + 2 + 2 * root.cornerSize) : 0
    readonly property real clipAcrossSize: bar && bar.geometry ? ((bar.geometry.thickness + root.cornerSize) * root.barRevealProgress) : 0
    readonly property var clipRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: (root.windowAlong - root.clipAlongSize) / 2,
        acrossPos: root.isStartEdge ? 0 : (root.windowAcross - root.clipAcrossSize),
        alongSize: root.clipAlongSize,
        acrossSize: root.clipAcrossSize
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var cardRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: 0,
        acrossPos: root.isStartEdge ? 0 : (root.clipAcrossSize - bar.geometry.thickness),
        alongSize: root.clipAlongSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var bodyRect: bar && bar.geometry ? bar.geometry.project({
        alongPos: root.cornerSize,
        acrossPos: 0,
        alongSize: root.clipAlongSize - 2 * root.cornerSize,
        acrossSize: bar.geometry.thickness
    }) : Qt.rect(0, 0, 0, 0)
    readonly property var offsetDelta: bar && bar.geometry ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

    anchors.fill: parent

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    Item {
        id: waterdropBarClip

        x: root.clipRect.x
        y: root.clipRect.y
        width: root.clipRect.width
        height: root.clipRect.height
        // Clip hides the pinned card on reveal-hide; the card itself never moves.
        clip: true

        // Full concaved card pinned at the edge of the animated clip —
        // the shape never moves. The clipping hides it when hiding.
        MatusConcavedRect {
            x: root.cardRect.x
            y: root.cardRect.y
            width: root.cardRect.width
            height: root.cardRect.height
            color: Theming.connectedSurface
            connectTop: !root.isVertical && root.isStartEdge
            connectBottom: !root.isVertical && !root.isStartEdge
            connectLeft: root.isVertical ? root.isStartEdge : true
            connectRight: root.isVertical ? !root.isStartEdge : true
            bodyX: root.bodyRect.x
            bodyY: root.bodyRect.y
            bodyWidth: root.bodyRect.width
            bodyHeight: root.bodyRect.height
            bottomLeftRadius: root.isVertical ? (!root.isStartEdge ? root.cornerSize : 0) : (root.isStartEdge ? root.cornerSize : 0)
            bottomRightRadius: root.isVertical ? (root.isStartEdge ? root.cornerSize : 0) : (root.isStartEdge ? root.cornerSize : 0)
            topLeftRadius: root.isVertical ? (!root.isStartEdge ? root.cornerSize : 0) : (!root.isStartEdge ? root.cornerSize : 0)
            topRightRadius: root.isVertical ? (root.isStartEdge ? root.cornerSize : 0) : (!root.isStartEdge ? root.cornerSize : 0)
            fillets: {
                if (root.cornerSize <= 0)
                    return []
                if (root.isVertical) {
                    const r = root.cornerSize
                    const t = root.frameThickness
                    const fx = root.isStartEdge ? (t - 1) : (width - t - r + 1)
                    return [
                        {
                            "x": fx,
                            "y": 0,
                            "size": r,
                            "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": fx,
                            "y": height - r,
                            "size": r,
                            "corner": root.isStartEdge ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        }
                    ]
                }
                return root.isStartEdge ? [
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
                ]
            }
        }
    }
}
