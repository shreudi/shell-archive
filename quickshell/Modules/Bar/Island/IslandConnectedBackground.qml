pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Connected Dynamic Island background renderer (M3-hug notch mode):
// Rendered inside ShellBackgrounds at z: 1 so it fuses into the screen frame ring
// with single-FBO compositing, zero double-blending seams, and shared shell blur.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property real frameThickness: 0

    // --- Local State ---
    readonly property var dynamicIsland: bar ? bar.dynamicIsland : null
    readonly property bool active: bar && bar.isIslandActive && dynamicIsland && (bar.isConnectedIsolated || (bar.isVertical && MatusConfig.bar.mode === "connected"))
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property real islandWidth: dynamicIsland ? (dynamicIsland.width > 0 ? dynamicIsland.width : dynamicIsland.currentWidth) : 0
    readonly property real islandHeight: dynamicIsland ? (dynamicIsland.height > 0 ? dynamicIsland.height : dynamicIsland.currentHeight) : 0
    readonly property real effectiveRadius: dynamicIsland ? dynamicIsland.effectiveRadius : cornerSize
    readonly property real revealProgress: (bar && bar.isVertical && bar.isIslandActive && bar.islandRevealProgress !== undefined) ? bar.islandRevealProgress : (bar ? bar.revealProgress : 1)

    anchors.fill: parent
    visible: root.active

    transform: Translate {
        x: root.bar && root.bar.isVertical ? 0 : (root.bar ? root.bar.orientationOffsetX : 0)
        y: root.bar && root.bar.isVertical ? root.bar.orientationOffsetY : 0
    }

    // Melt-hide clipping container: stays anchored at y=0 or bottom while reveal progress shrinks
    Item {
        id: clipContainer

        anchors.left: parent.left
        anchors.right: parent.right
        y: !root.isBottom ? 0 : (parent.height - height)
        height: (root.islandHeight + root.cornerSize + 2) * root.revealProgress
        clip: true

        MatusConcavedRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: !root.isBottom ? 0 : (parent.height - height)
            width: root.islandWidth + 2 * root.cornerSize
            height: root.islandHeight
            color: Theming.connectedSurface
            connectTop: !root.isBottom
            connectBottom: root.isBottom
            connectLeft: true
            connectRight: true
            bodyX: root.cornerSize
            bodyWidth: root.islandWidth
            topLeftRadius: root.isBottom ? root.effectiveRadius : 0
            topRightRadius: root.isBottom ? root.effectiveRadius : 0
            bottomLeftRadius: !root.isBottom ? root.effectiveRadius : 0
            bottomRightRadius: !root.isBottom ? root.effectiveRadius : 0
            fillets: root.cornerSize <= 0 ? [] : (!root.isBottom ? [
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
                ])
        }
    }
}
