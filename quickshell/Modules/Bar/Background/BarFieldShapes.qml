pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Bar

// Blob-field feeder for the connected bar silhouettes: the waterdrop pill and
// the connected-isolated section islands as shape descriptors. Each shape grows
// across from the bezel with the bar reveal progress, keeps bezel-side corners
// at 0 while attached, and joins the frame ring — the union replaces the old
// clip melt and concave fillets. Geometry speaks along/across through
// BarGeometry.project exactly like the clip-based backgrounds.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property bool hasBar: false

    readonly property var shapes: {
        if (!MatusConfig.appearance.blobChrome || !root.hasBar || !root.bar || !root.bar.geometry)
            return []
        if (root.bar.geometry.isWaterdrop)
            return [root._waterdropShape()]
        if (root.bar.geometry.isConnectedIsolated)
            return root._isolatedShapes()
        return []
    }

    // --- Geometry (mirrors the clip-based backgrounds) ---
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property bool _isStartEdge: bar && bar.geometry ? bar.geometry.edge === BarGeometry.Edge.Start : true
    readonly property real _windowAlong: bar && bar.geometry ? (bar.geometry.isVertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real _windowAcross: bar && bar.geometry ? (bar.geometry.isVertical ? bar.geometry.windowWidth : bar.geometry.windowHeight) : 0
    readonly property var _offsetDelta: bar && bar.geometry ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

    // --- Functions ---
    // Bezel-side corners stay 0 (flush in the frame band), the free edge rounds.
    function _corners(geometry) {
        const c = root.cornerSize
        if (geometry.orientation === BarGeometry.Orientation.Horizontal)
            return geometry.edge === BarGeometry.Edge.Start ? {
                tl: 0,
                tr: 0,
                br: c,
                bl: c
            } : {
                tl: c,
                tr: c,
                br: 0,
                bl: 0
            }
        return geometry.edge === BarGeometry.Edge.Start ? {
            tl: 0,
            tr: c,
            br: c,
            bl: 0
        } : {
            tl: c,
            tr: 0,
            br: 0,
            bl: c
        }
    }

    // Centered pill grown across from the bezel; deep fuse for the generous waterdrop flare.
    function _waterdropShape() {
        const bar = root.bar
        const g = bar.geometry
        const progress = bar.state.revealProgress
        const t = g.thickness
        const across = Math.min(t, (t + root.cornerSize) * progress)
        const alongSize = g.length + 2 + 2 * root.cornerSize
        const rect = g.project({
            alongPos: (root._windowAlong - alongSize) / 2,
            acrossPos: root._isStartEdge ? 0 : (root._windowAcross - across),
            alongSize: alongSize,
            acrossSize: across
        })
        return {
            id: "barMiddle",
            x: rect.x + root._offsetDelta.x,
            y: rect.y + root._offsetDelta.y,
            width: rect.width,
            height: rect.height,
            corners: root._corners(g),
            joins: "frame",
            fuse: root.cornerSize * 2
        }
    }

    function _isolatedShapes() {
        const bar = root.bar
        const g = bar.geometry
        const progress = bar.state.revealProgress
        const t = g.thickness
        const vertical = g.orientation === BarGeometry.Orientation.Vertical
        const acrossFull = vertical ? t + root.cornerSize : t
        const across = Math.min(acrossFull, (t + root.cornerSize + 2) * progress)
        const corners = root._corners(g)
        const sideMargin = g.frameInset + g.sectionIslandSideMargin
        const shapes = []
        // Section footprints match the old card math; all orientations share the
        // along layout, only the across extent differs.
        const specs = [
            {
                id: "barLeft",
                alongPos: sideMargin,
                alongSize: bar.leftSectionAlongSize + root.cornerSize,
                exists: bar.hasLeftSection
            },
            {
                id: "barMiddle",
                alongPos: (root._windowAlong - (bar.middleSectionAlongSize + 2 * root.cornerSize)) / 2,
                alongSize: bar.middleSectionAlongSize + 2 * root.cornerSize,
                // hasMiddleSection is already island-gated in BarContent
                exists: bar.hasMiddleSection
            },
            {
                id: "barRight",
                alongPos: root._windowAlong - bar.rightSectionAlongSize - root.cornerSize - sideMargin,
                alongSize: bar.rightSectionAlongSize + root.cornerSize,
                exists: bar.hasRightSection
            }
        ]
        for (let i = 0; i < specs.length; i++) {
            const s = specs[i]
            if (!s.exists || s.alongSize <= root.cornerSize)
                continue
            const rect = g.project({
                alongPos: s.alongPos,
                acrossPos: root._isStartEdge ? 0 : (root._windowAcross - across),
                alongSize: s.alongSize,
                acrossSize: across
            })
            shapes.push({
                id: s.id,
                x: rect.x + root._offsetDelta.x,
                y: rect.y + root._offsetDelta.y,
                width: rect.width,
                height: rect.height,
                corners: corners,
                joins: "frame",
                fuse: root.cornerSize
            })
        }
        return shapes
    }
}
