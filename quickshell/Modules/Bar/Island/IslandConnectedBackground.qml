pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar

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
    // Bar edge as geometry Orientation/Edge; MatusConfig fallback covers the null-bar startup edge.
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool active: bar && bar.geometry.isDynamicIslandActive && dynamicIsland && (bar.geometry.isConnectedIsolated || (root.barOrientation === BarGeometry.Orientation.Vertical && MatusConfig.bar.mode === "connected"))
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property real islandWidth: dynamicIsland ? (dynamicIsland.width > 0 ? dynamicIsland.width : dynamicIsland.currentWidth) : 0
    readonly property real islandHeight: dynamicIsland ? (dynamicIsland.height > 0 ? dynamicIsland.height : dynamicIsland.currentHeight) : 0
    readonly property real effectiveRadius: dynamicIsland ? dynamicIsland.effectiveRadius : cornerSize
    readonly property real revealProgress: (bar && root.barOrientation === BarGeometry.Orientation.Vertical && bar.geometry.isDynamicIslandActive && bar.state.dynamicIslandRevealProgress !== undefined) ? bar.state.dynamicIslandRevealProgress : (bar ? bar.state.revealProgress : 1)
    readonly property var slideDelta: bar ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

    // Blob-field feeder (behind blobChrome): the notch as one shape growing
    // across from the bezel with the reveal progress — the union with the frame
    // ring replaces the melt-clip container and the concave fillets.
    readonly property var fieldShapes: {
        if (!MatusConfig.appearance.blobChrome || !root.active || !root.bar || root.islandWidth <= 0)
            return []
        const across = Math.min(root.islandHeight, (root.islandHeight + root.cornerSize + 2) * root.revealProgress)
        if (across <= 0)
            return []
        const bottomDock = root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End
        const w = root.islandWidth + 2 * root.cornerSize
        return [
            {
                id: "island",
                x: (root.width - w) / 2 + root.slideDelta.x,
                y: bottomDock ? (root.height - across + root.slideDelta.y) : root.slideDelta.y,
                width: w,
                height: across,
                corners: bottomDock ? {
                    tl: root.effectiveRadius,
                    tr: root.effectiveRadius,
                    br: 0,
                    bl: 0
                } : {
                    tl: 0,
                    tr: 0,
                    br: root.effectiveRadius,
                    bl: root.effectiveRadius
                },
                joins: "frame",
                fuse: root.cornerSize
            }
        ]
    }

    anchors.fill: parent
    visible: root.active

    transform: Translate {
        x: root.slideDelta.x
        y: root.slideDelta.y
    }

    // Melt-hide clipping container: stays anchored at y=0 or bottom while reveal progress shrinks
    // (kept as the !blobChrome rollback path)
    Item {
        id: clipContainer

        visible: !MatusConfig.appearance.blobChrome
        anchors.left: parent.left
        anchors.right: parent.right
        y: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? 0 : (parent.height - height)
        height: (root.islandHeight + root.cornerSize + 2) * root.revealProgress
        clip: true

        MatusConcavedRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? 0 : (parent.height - height)
            width: root.islandWidth + 2 * root.cornerSize
            height: root.islandHeight
            color: Theming.connectedSurface
            connectTop: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End)
            connectBottom: root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End
            connectLeft: true
            connectRight: true
            bodyX: root.cornerSize
            bodyWidth: root.islandWidth
            topLeftRadius: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            topRightRadius: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            bottomLeftRadius: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            bottomRightRadius: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            fillets: root.cornerSize <= 0 ? [] : (!(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? [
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
