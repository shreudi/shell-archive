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

    property var bar: null
    property bool hasBar: false
    property bool frameActive: false

    readonly property var shapes: {
        if (!root.hasBar || !root.bar || !root.bar.geometry)
            return []
        if (root.bar.geometry.isWaterdrop)
            return [root._waterdropShape()]
        if (root.bar.geometry.isConnectedIsolated)
            return root._isolatedShapes()
        return []
    }

    // Along-across mirrors of the clip-based backgrounds' geometry
    readonly property real cornerSize: MatusConfig.bar.roundCornerSize
    readonly property bool _isStartEdge: bar && bar.geometry ? bar.geometry.edge === BarGeometry.Edge.Start : true
    readonly property real _windowAlong: bar && bar.geometry ? (bar.geometry.isVertical ? bar.geometry.windowHeight : bar.geometry.windowWidth) : 0
    readonly property real _windowAcross: bar && bar.geometry ? (bar.geometry.isVertical ? bar.geometry.windowWidth : bar.geometry.windowHeight) : 0
    readonly property var _offsetDelta: bar && bar.geometry ? bar.geometry.offsetDelta(bar.state.alongOffset, 0) : Qt.rect(0, 0, 0, 0)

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

    function _isolatedCorners(geometry, id) {
        const corners = root._corners(geometry)
        if (!root.frameActive)
            return corners
        if (geometry.isVertical) {
            if (geometry.edge === BarGeometry.Edge.Start) {
                if (id === "barLeft")
                    corners.tr = 0
                else if (id === "barRight")
                    corners.br = 0
            } else {
                if (id === "barLeft")
                    corners.tl = 0
                else if (id === "barRight")
                    corners.bl = 0
            }
            return corners
        }
        if (geometry.edge === BarGeometry.Edge.Start) {
            if (id === "barLeft")
                corners.bl = 0
            else if (id === "barRight")
                corners.br = 0
        } else {
            if (id === "barLeft")
                corners.tl = 0
            else if (id === "barRight")
                corners.tr = 0
        }
        return corners
    }

    // Centered pill grown across from the bezel; deep fuse for the generous waterdrop flare.
    // Footprint is the old visible body (length + 2): the card's cornerSize strips only
    // gave the concave fillets room to paint, which the union does not need.
    function _waterdropShape() {
        const bar = root.bar
        const g = bar.geometry
        const progress = bar.state.revealProgress
        const t = g.thickness
        const across = Math.min(t, (t + root.cornerSize) * progress)
        const alongSize = g.length + 2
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
        // Across extent is the old visible body (t) in every orientation — the legacy
        // vertical card's extra cornerSize strip only gave the fillets room to paint.
        const acrossFull = t
        const across = Math.min(acrossFull, (t + root.cornerSize + 2) * progress)
        const sideMargin = g.frameInset + g.sectionIslandSideMargin
        const shapes = []
        // Section footprints are the old visible bodies (card strips dropped — the
        // union flares from the body edge); all orientations share the along layout.
        const specs = [
            {
                id: "barLeft",
                alongPos: sideMargin,
                alongSize: bar.leftSectionAlongSize,
                exists: bar.hasLeftSection
            },
            {
                id: "barMiddle",
                alongPos: (root._windowAlong - bar.middleSectionAlongSize) / 2,
                alongSize: bar.middleSectionAlongSize,
                // hasMiddleSection is already island-gated in BarContent
                exists: bar.hasMiddleSection
            },
            {
                id: "barRight",
                alongPos: root._windowAlong - bar.rightSectionAlongSize - sideMargin,
                alongSize: bar.rightSectionAlongSize,
                exists: bar.hasRightSection
            }
        ]
        for (let i = 0; i < specs.length; i++) {
            const s = specs[i]
            if (!s.exists || s.alongSize <= 0)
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
                corners: root._isolatedCorners(g, s.id),
                joins: "frame",
                fuse: root.cornerSize
            })
        }
        return shapes
    }
}
