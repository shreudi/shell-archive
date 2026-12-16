pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import "../../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar

// Background shell shape of the bar popout. Top-edge popouts (EdgeAnchoredTop,
// the vertical-bar Dashboard) are not bar-attached and render through
// BarPopoutTopBackground instead.
Item {
    id: root

    property bool hasBar: false

    // Popouts only load on the primary screen (overlaysLoader gate);
    readonly property var _overlays: {
        if (!root.hasBar)
            return []
        const all = MatusOverlays.visibleOverlays
        const out = []
        for (let i = 0; i < all.length; i++) {
            const o = all[i]
            if (o && o.isPopout === true && o.isEdgeAnchored !== true)
                out.push(o)
        }
        return out
    }
    readonly property var _focusPopout: {
        const active = MatusOverlays.activeOverlay
        if (root.hasBar && active && active.isPopout === true && active.isEdgeAnchored !== true)
            return active
        return root._overlays.length > 0 ? root._overlays[root._overlays.length - 1] : null
    }
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    // Jelly across extents in px for the focused popout, shared by coupling.
    readonly property real _acrossWidth: root._focusPopout ? BlobJelly.jellyExtent(_focusPopout.popupWidth, _focusPopout.roundedCornerRadius, _focusPopout.contentSpatialProgress) : 0
    readonly property real _acrossHeight: root._focusPopout ? BlobJelly.jellyExtent(_focusPopout.contentHeight, _focusPopout.roundedCornerRadius, _focusPopout.contentSpatialProgress) : 0
    // Active-axis motion extent + anchor section id, consumed by BarFieldShapes
    // so the bar section this popout grew from bounces when the popout closes.
    readonly property var barMotion: coupling
    // The close slap: the popout slams back into the bar — the frame segment
    // under it pushes in and springs back (band-wide reach, band-scaled depth,
    // hot spring from the popout; the blob uses its separate, gentler spring).
    // Open stays clean — the spring is close-biased. Waterdrop doubles the
    // depth base: the short pill absorbs less of the bend, so the same
    // amplitude reads weaker there than along a full-width hugging band.
    // Blob-field feeder (connected popouts): the body rect with docked-edge
    // corners at 0 and open corners at radiusLg — the union with the bar shape /
    // frame ring replaces the concave flare fillets and the hugging extra
    // RoundCorners. Float popouts stay on the plain Rectangle; connected-styled
    // popouts on a float bar ride the field's float material (surface + fade).
    readonly property var fieldFeed: ({
            shapes: (() => {
                    const list = root._overlays
                    if (list.length === 0)
                        return []
                    const shapes = []
                    const lg = Theming.radiusLg
                    for (let i = 0; i < list.length; i++) {
                        const p = list[i]
                        if (!p || !p.isConnected)
                            continue
                        const orientation = p.isSideOpen ? BlobFieldShapes.Vertical : BlobFieldShapes.Horizontal
                        const edge = p.growthEdge
                        const corners = BlobFieldShapes.edgeCorners(orientation, edge === BarGeometry.Edge.Start, lg)
                        // Hugging popouts keep their docked-edge corners at 0
                        if (p.isHugging) {
                            if (p.isSideOpen) {
                                if (p.isDockedTop)
                                    corners[edge === BarGeometry.Edge.Start ? "tr" : "tl"] = 0
                                if (p.isDockedBottom)
                                    corners[edge === BarGeometry.Edge.Start ? "br" : "bl"] = 0
                            } else {
                                if (p.isLeft)
                                    corners[edge === BarGeometry.Edge.Start ? "bl" : "tl"] = 0
                                if (p.isRight)
                                    corners[edge === BarGeometry.Edge.Start ? "br" : "tr"] = 0
                            }
                        }
                        const filletSize = p.roundedCornerRadius
                        // Across extents front-load the union landing and ride the driver's
                        // overshoot tail (jellyExtent): the blob pokes past its resting footprint
                        // and settles back — the Caelestia drop — instead of landing silently.
                        const acrossWidth = BlobJelly.jellyExtent(p.popupWidth, filletSize, p.contentSpatialProgress)
                        const acrossHeight = BlobJelly.jellyExtent(p.contentHeight, filletSize, p.contentSpatialProgress)
                        const flareLeft = orientation === BlobFieldShapes.Horizontal && (p.isRight || p.doubleRoundedCorners)
                        const flareRight = orientation === BlobFieldShapes.Horizontal && (p.isLeft || p.doubleRoundedCorners)
                        const flareTop = orientation === BlobFieldShapes.Vertical && (p.isDockedBottom || p.doubleRoundedCorners)
                        const flareBottom = orientation === BlobFieldShapes.Vertical && (p.isDockedTop || p.doubleRoundedCorners)
                        const bodyX = orientation === BlobFieldShapes.Vertical ? (edge === BarGeometry.Edge.Start ? 0 : Math.max(0, p.bgWidth - acrossWidth)) : (flareLeft ? filletSize : 0)
                        const bodyY = orientation === BlobFieldShapes.Vertical ? (flareTop ? filletSize : 0) : (edge === BarGeometry.Edge.End ? Math.max(0, p.bgHeight - acrossHeight) : 0)
                        const bodyWidth = orientation === BlobFieldShapes.Vertical ? acrossWidth : (p.bgWidth - bodyX - (flareRight ? filletSize : 0))
                        const bodyHeight = orientation === BlobFieldShapes.Vertical ? Math.max(0, p.bgHeight - bodyY - (flareBottom ? filletSize : 0)) : acrossHeight
                        const fuseScale = BlobJelly.fuseScale(Math.min(bodyWidth, bodyHeight), filletSize)
                        // Edge-anchored top/bottom popouts keep their FULL width through the
                        // whole close (user-approved): no perpendicular area-preserve squash on
                        // blob or content — only the across axis collapses toward the edge.
                        const body = BlobJelly.rectFor(Qt.rect(p.bgX + bodyX, p.bgY + bodyY, Math.max(0, bodyWidth), Math.max(0, bodyHeight)), orientation === BlobFieldShapes.Horizontal, p.stretch, edge === BarGeometry.Edge.Start, p.isSideOpen)
                        // Melt into the bar section it grew from; the frame is the always-valid
                        // fallback (hugging mode has no bar shapes — the bar IS the ring).
                        const joins = p.isLeft ? ["barLeft", "frame"] : p.isRight ? ["barRight", "frame"] : ["barMiddle", "frame"]
                        shapes.push(BlobFieldShapes.bodyShape("popout-" + i, body, corners, {
                            joins: joins,
                            fuse: filletSize * fuseScale,
                            material: root.barConnected ? 0 : 1
                        }))
                    }
                    return shapes
                })(),
            dents: (() => {
                    const out = []
                    const list = root._overlays
                    for (let i = 0; i < list.length; i++) {
                        const d = list[i].dent
                        if (d)
                            out.push(d)
                    }
                    return out
                })(),
            shapeDent: (() => {
                    const p = root._focusPopout
                    const dent = p ? p.dent : null
                    const geometry = p && p.bar ? p.bar.geometry : null
                    if (!dent || !geometry || (!geometry.isFloatFree && !geometry.isWaterdrop))
                        return null
                    const floatPill = geometry.isFloatFree
                    const acrossRadius = floatPill ? geometry.thickness : dent.radius
                    return ({
                            x: dent.x,
                            y: dent.y,
                            radiusX: p.isSideOpen ? acrossRadius : dent.radius,
                            radiusY: p.isSideOpen ? dent.radius : acrossRadius,
                            depth: dent.depth,
                            target: "barMiddle"
                        })
                })(),
            deforms: ({})
        })

    function _motionAnchor(p) {
        if (p.bar && p.bar.geometry && p.bar.geometry.isFloatFree) {
            const section = p.effectiveAnchorWidget ? p.bar.getSectionForWidgetItem(p.effectiveAnchorWidget) : p.effectiveAnchorSection
            return section === "left" ? "barLeft" : section === "right" ? "barRight" : "barMiddle"
        }
        return p.isLeft ? "barLeft" : p.isRight ? "barRight" : "barMiddle"
    }

    visible: root._overlays.length > 0
    anchors.fill: parent

    QtObject {
        id: coupling

        property real across: root._focusPopout ? (root._focusPopout.isSideOpen ? root._acrossWidth : root._acrossHeight) : 0
        property string anchor: root._focusPopout ? root._motionAnchor(root._focusPopout) : ""
        property bool compress: root._focusPopout ? root._focusPopout.isSideOpen : true
    }

    // Floating-mode cards
    Repeater {
        model: root._overlays

        Rectangle {
            required property var modelData

            visible: modelData !== null && !modelData.isConnected
            x: modelData.bgX
            y: modelData.bgY
            width: modelData.bgWidth
            height: modelData.bgHeight
            radius: Theming.radiusLg
            color: Theming.surface
            opacity: modelData.floatOpacity

            transform: Translate {
                x: modelData.floatOffsetX
                y: modelData.floatOffsetY
            }
        }
    }
}
