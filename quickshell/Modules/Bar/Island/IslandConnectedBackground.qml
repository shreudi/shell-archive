pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import QtQuick
import qs.Core
import qs.Modules.Bar

// Feeds the connected dynamic-island notch to the blob field.
Item {
    id: root

    property var bar: null
    property bool frameActive: false

    readonly property var dynamicIsland: bar ? bar.dynamicIsland : null
    // Bar edge as geometry Orientation/Edge; MatusConfig fallback covers the null-bar startup edge.
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property bool active: bar && dynamicIsland && bar.geometry.isDynamicIslandNotch
    readonly property real _cornerSize: MatusConfig.bar.roundCornerSize
    readonly property real effectiveRadius: dynamicIsland ? dynamicIsland.effectiveRadius : _cornerSize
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
        const across = Math.min(rect.height, (rect.height + root._cornerSize) * root.revealProgress)
        if (across <= 0)
            return []
        const islandCorners = BlobFieldShapes.edgeCorners(BlobFieldShapes.Horizontal, islandAtTop, root.effectiveRadius)
        const shapes = [
            {
                id: "island",
                x: rect.x + root.islandOffset.x,
                y: (islandAtTop ? 0 : g.windowHeight - across) + root.islandOffset.y,
                width: rect.width,
                height: across,
                corners: islandCorners,
                joins: root.frameActive ? "frame" : "islandEdge",
                fuse: root._cornerSize,
                material: 0
            }
        ]
        if (!root.frameActive) {
            const k = root._cornerSize
            shapes.push(BlobFieldShapes.edgeShape("islandEdge", Qt.rect(-k, islandAtTop ? -k : g.windowHeight, g.windowWidth + 2 * k, k)))
        }
        return shapes
    }

    anchors.fill: parent
    visible: root.active
}
