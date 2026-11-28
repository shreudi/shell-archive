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
    readonly property bool active: bar && dynamicIsland && bar.geometry.isDynamicIslandNotch
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property real effectiveRadius: dynamicIsland ? dynamicIsland.effectiveRadius : cornerSize
    readonly property real revealProgress: (bar && root.barOrientation === BarGeometry.Orientation.Vertical && bar.geometry.isDynamicIslandActive && bar.state.dynamicIslandRevealProgress !== undefined) ? bar.state.dynamicIslandRevealProgress : (bar ? bar.state.revealProgress : 1)
    readonly property var islandOffset: bar && bar.dynamicIslandHitbox ? bar.dynamicIslandHitbox.offsetDelta : Qt.rect(0, 0, 0, 0)

    // The island stays top-centered on vertical bars; its own hitbox is the
    // screen-space source of truth, independent of the bar's orientation.
    readonly property var fieldShapes: {
        if (!root.active || !root.bar || MatusConfig.bar.mode !== "connected")
            return []
        const g = root.bar.geometry
        const rect = root.bar.dynamicIslandHitbox.hitboxRect
        if (rect.width <= 0 || rect.height <= 0)
            return []
        const islandAtTop = g.isVertical || g.edge === BarGeometry.Edge.Start
        const across = Math.min(rect.height, (rect.height + root.cornerSize + 2) * root.revealProgress)
        if (across <= 0)
            return []
        const islandCorners = islandAtTop ? {
            tl: 0,
            tr: 0,
            br: root.effectiveRadius,
            bl: root.effectiveRadius
        } : {
            tl: root.effectiveRadius,
            tr: root.effectiveRadius,
            br: 0,
            bl: 0
        }
        const shapes = [
            {
                id: "island",
                x: rect.x + root.islandOffset.x,
                y: (islandAtTop ? 0 : g.windowHeight - across) + root.islandOffset.y,
                width: rect.width,
                height: across,
                corners: islandCorners,
                joins: root.frameActive ? "frame" : "islandEdge",
                fuse: root.cornerSize,
                material: 0
            }
        ]
        if (!root.frameActive) {
            const k = root.cornerSize
            shapes.push({
                id: "islandEdge",
                x: -k,
                y: islandAtTop ? -k : g.windowHeight,
                width: g.windowWidth + 2 * k,
                height: k,
                corners: {
                    tl: 0,
                    tr: 0,
                    br: 0,
                    bl: 0
                },
                material: 0
            })
        }
        return shapes
    }

    anchors.fill: parent
    visible: root.active
}
