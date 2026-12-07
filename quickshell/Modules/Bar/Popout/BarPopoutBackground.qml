pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import "../../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar

// Background shell shape of the bar popout.
Item {
    id: root

    property bool hasBar: false

    // Popouts only load on the primary screen (overlaysLoader gate);
    readonly property var activeOverlay: MatusOverlays.activeOverlay
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar && activeOverlay.isPopout === true
    readonly property var _popout: root.hasOverlay ? root.activeOverlay : null
    readonly property var _dentPopout: {
        const closing = MatusOverlays.closingPopout
        if (closing && closing.isPopout === true)
            return closing
        return root._popout
    }
    // Resolved blob growth edge (the docked edge the popout and content pin to).
    readonly property int _edge: root._popout ? root._popout.growthEdge : BarGeometry.Edge.Start
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    // Jelly across extents in px, one per growth axis (side-open grows across
    // width, top/bottom across height) — shared by the field shapes and the spring.
    readonly property real _acrossWidth: root._popout ? BlobJelly.jellyExtent(_popout.popupWidth, _popout.roundedCornerRadius, _popout.contentSpatialProgress) : 0
    readonly property real _acrossHeight: root._popout ? BlobJelly.jellyExtent(_popout.contentHeight, _popout.roundedCornerRadius, _popout.contentSpatialProgress) : 0
    // Active-axis motion extent + anchor section id, consumed by BarFieldShapes
    // so the bar section this popout grew from bounces when the popout closes.
    // The coupling only applies when the popout actually grows from the bar's
    // docked edge: a top-edge popout on a vertical bar (Dashboard,
    // EdgeAnchoredTop) must not bounce the side bar — the frame-band dent
    // below still applies there.
    readonly property bool _barOriginated: {
        const p = root._popout
        if (!p)
            return false
        return (p.barOrientation === BarGeometry.Orientation.Vertical && p.isSideOpen) || (p.barOrientation === BarGeometry.Orientation.Horizontal && !p.isSideOpen)
    }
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
                    const p = root._popout
                    if (!p || !p.isConnected)
                        return []
                    const orientation = p.isSideOpen ? BlobFieldShapes.Vertical : BlobFieldShapes.Horizontal
                    const edge = root._edge
                    const lg = Theming.radiusLg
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
                    const acrossWidth = root._acrossWidth
                    const acrossHeight = root._acrossHeight
                    const flareLeft = orientation === BlobFieldShapes.Horizontal && (p.isLeft || p.doubleRoundedCorners)
                    const flareRight = orientation === BlobFieldShapes.Horizontal && (p.isRight || p.doubleRoundedCorners)
                    const flareTop = orientation === BlobFieldShapes.Vertical && (p.isDockedBottom || p.doubleRoundedCorners)
                    const flareBottom = orientation === BlobFieldShapes.Vertical && (p.isDockedTop || p.doubleRoundedCorners)
                    const bodyX = orientation === BlobFieldShapes.Vertical ? (edge === BarGeometry.Edge.Start ? 0 : Math.max(0, width - acrossWidth)) : (flareLeft ? filletSize : 0)
                    const bodyY = orientation === BlobFieldShapes.Vertical ? (flareTop ? filletSize : 0) : (edge === BarGeometry.Edge.End ? Math.max(0, height - acrossHeight) : 0)
                    const bodyWidth = orientation === BlobFieldShapes.Vertical ? acrossWidth : (width - bodyX - (flareRight ? filletSize : 0))
                    const bodyHeight = orientation === BlobFieldShapes.Vertical ? Math.max(0, height - bodyY - (flareBottom ? filletSize : 0)) : acrossHeight
                    const fuseScale = BlobJelly.fuseScale(Math.min(bodyWidth, bodyHeight), filletSize)
                    // Edge-anchored top/bottom popouts keep their FULL width through the
                    // whole close (user-approved): no perpendicular area-preserve squash on
                    // blob or content — only the across axis collapses toward the edge.
                    const body = BlobJelly.rectFor(Qt.rect(root.x + bodyX, root.y + bodyY, Math.max(0, bodyWidth), Math.max(0, bodyHeight)), orientation === BlobFieldShapes.Horizontal, p.stretch, edge === BarGeometry.Edge.Start, p.isSideOpen)
                    // Melt into the bar section it grew from; the frame is the always-valid
                    // fallback (hugging mode has no bar shapes — the bar IS the ring).
                    const joins = p.isLeft ? ["barLeft", "frame"] : p.isRight ? ["barRight", "frame"] : ["barMiddle", "frame"]
                    return [BlobFieldShapes.bodyShape("popout", body, corners, {
                            joins: joins,
                            fuse: filletSize * fuseScale,
                            material: root.barConnected ? 0 : 1
                        })]
                })(),
            dent: root._dentPopout ? root._dentPopout.dent : null,
            shapeDent: (() => {
                    const p = root._popout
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

    visible: hasOverlay
    x: hasOverlay ? activeOverlay.bgX : 0
    y: hasOverlay ? activeOverlay.bgY : 0
    width: hasOverlay ? activeOverlay.bgWidth : 0
    height: hasOverlay ? activeOverlay.bgHeight : 0

    QtObject {
        id: coupling

        property real across: root._popout && root._barOriginated ? (root._popout.isSideOpen ? root._acrossWidth : root._acrossHeight) : 0
        property string anchor: root._popout && root._barOriginated ? root._motionAnchor(root._popout) : ""
        property bool compress: root._popout ? root._popout.isSideOpen : true
    }

    // Floating-mode card (single rectangle)
    Rectangle {
        visible: root.hasOverlay && !root.activeOverlay.isConnected
        anchors.fill: parent
        radius: Theming.radiusLg
        color: Theming.surface
    }
}
