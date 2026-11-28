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
    property bool frameActive: false

    // --- Local State ---
    readonly property var dynamicIsland: bar ? bar.dynamicIsland : null
    // Bar edge as geometry Orientation/Edge; MatusConfig fallback covers the null-bar startup edge.
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool active: bar && dynamicIsland && bar.geometry.isDynamicIslandNotch
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property real islandWidth: dynamicIsland ? (dynamicIsland.width > 0 ? dynamicIsland.width : dynamicIsland.currentWidth) : 0
    readonly property real islandHeight: dynamicIsland ? (dynamicIsland.height > 0 ? dynamicIsland.height : dynamicIsland.currentHeight) : 0
    readonly property real effectiveRadius: dynamicIsland ? dynamicIsland.effectiveRadius : cornerSize
    readonly property real revealProgress: (bar && root.barOrientation === BarGeometry.Orientation.Vertical && bar.geometry.isDynamicIslandActive && bar.state.dynamicIslandRevealProgress !== undefined) ? bar.state.dynamicIslandRevealProgress : (bar ? bar.state.revealProgress : 1)
    // The island rides the bar's melt slide only when fused to it — a float-bar
    // island hides across off-screen on its own, never along with the bar.
    readonly property var slideDelta: bar && root.frameActive ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

    // Blob-field feeder: the notch as one shape growing across from the bezel
    // with the reveal progress — the union with the frame ring replaces the
    // melt-clip container and the concave fillets. Without a frame (float bar)
    // a synthetic strip just off the screen edge keeps the flare look, and hide
    // flattens toward the edge instead of the ring.
    // Uses bar.geometry.project() so both horizontal and vertical bars map
    // along/across correctly without manual orientation branching.
    readonly property var fieldShapes: {
        if (!root.active || !root.bar || root.islandWidth <= 0 || MatusConfig.bar.island.transparent)
            return []
        const g = root.bar.geometry
        const across = Math.min(root.islandHeight, (root.islandHeight + root.cornerSize + 2) * root.revealProgress)
        if (across <= 0)
            return []
        // Footprint is the old visible body (islandWidth); the card's cornerSize strips
        // only gave the concave fillets room to paint, which the union does not need.
        const w = root.islandWidth
        const windowAlong = g.isVertical ? g.windowHeight : g.windowWidth
        const windowAcross = g.isVertical ? g.windowWidth : g.windowHeight
        const startEdge = g.edge === BarGeometry.Edge.Start
        // Island centred along the bar edge, growing across from the bezel.
        const rect = g.project({
            alongPos: (windowAlong - w) / 2,
            acrossPos: startEdge ? 0 : (windowAcross - across),
            alongSize: w,
            acrossSize: across
        })
        // Free-edge corners round; bezel-side corners stay 0 (flush in frame band).
        const islandCorners = startEdge
            ? (g.isVertical ? { tl: 0, tr: root.effectiveRadius, br: root.effectiveRadius, bl: 0 }
                            : { tl: 0, tr: 0, br: root.effectiveRadius, bl: root.effectiveRadius })
            : (g.isVertical ? { tl: root.effectiveRadius, tr: 0, br: 0, bl: root.effectiveRadius }
                            : { tl: root.effectiveRadius, tr: root.effectiveRadius, br: 0, bl: 0 })
        const shapes = [
            {
                id: "island",
                x: rect.x + root.slideDelta.x,
                y: rect.y + root.slideDelta.y,
                width: rect.width,
                height: rect.height,
                corners: islandCorners,
                joins: root.frameActive ? "frame" : "islandEdge",
                fuse: root.cornerSize
            }
        ]
        if (!root.frameActive) {
            // Synthetic strip just off the screen bezel so the blob union keeps
            // the flare look and hide flattens toward the edge, not into nothing.
            const k = root.cornerSize
            const edgeRect = g.project({
                alongPos: -k,
                acrossPos: startEdge ? -k : windowAcross,
                alongSize: windowAlong + 2 * k,
                acrossSize: k
            })
            shapes.push({
                id: "islandEdge",
                x: edgeRect.x,
                y: edgeRect.y,
                width: edgeRect.width,
                height: edgeRect.height,
                corners: { tl: 0, tr: 0, br: 0, bl: 0 }
            })
        }
        return shapes
    }

    anchors.fill: parent
    visible: root.active

    transform: Translate {
        x: root.slideDelta.x
        y: root.slideDelta.y
    }
}
