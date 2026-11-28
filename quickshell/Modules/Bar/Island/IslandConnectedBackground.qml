pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Bar

// Connected Dynamic Island background renderer (M3-hug notch mode):
// Rendered inside ShellBackgrounds at z: 1 so it fuses into the screen frame ring
// with single-FBO compositing, zero double-blending seams, and shared shell blur.
Item {
    id: root

    // --- Public API ---
    property var bar: null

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

    // Blob-field feeder: the notch as one shape growing across from the bezel
    // with the reveal progress — the union with the frame ring replaces the
    // melt-clip container and the concave fillets.
    readonly property var fieldShapes: {
        if (!root.active || !root.bar || root.islandWidth <= 0)
            return []
        const across = Math.min(root.islandHeight, (root.islandHeight + root.cornerSize + 2) * root.revealProgress)
        if (across <= 0)
            return []
        const bottomDock = root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End
        // Footprint is the old visible body (islandWidth); the card's cornerSize strips
        // only gave the concave fillets room to paint, which the union does not need.
        const w = root.islandWidth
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
}
