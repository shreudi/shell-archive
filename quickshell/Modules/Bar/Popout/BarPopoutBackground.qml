pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import QtQuick
import qs.Core
import qs.Modules.Bar

// Background shell shape of the bar popout.
Item {
    id: root

    property bool hasBar: false

    // Popouts only load on the primary screen (overlaysLoader gate);
    readonly property var activeOverlay: MatusOverlays.activeOverlay
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar && activeOverlay.isPopout === true
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    // Chrome fade follows the bar: bezel-opaque only when the bar itself is connected
    // (local 1 = fade applied once by the shellBackground layer, avoiding junction seams)
    readonly property real chromeOpacity: (root.hasOverlay && root.activeOverlay.isConnected && root.barConnected) ? 1 : Theming.floatSurfaceOpacity

    // Blob-field feeder (connected popouts): the body rect with docked-edge
    // corners at 0 and open corners at radiusLg — the union with the bar shape /
    // frame ring replaces the concave flare fillets and the hugging extra
    // RoundCorners. Float popouts stay on the plain Rectangle; connected-styled
    // popouts on a float bar ride the field's float material (surface + fade).
    readonly property var fieldShapes: {
        const p = root.hasOverlay ? root.activeOverlay : null
        if (!p || !p.isConnected)
            return []
        const orientation = p.isSideOpen ? BlobFieldShapes.Vertical : BlobFieldShapes.Horizontal
        const edge = p.isSideOpen ? ((p.barOrientation === BarGeometry.Orientation.Vertical && p.barEdge === BarGeometry.Edge.Start) ? BarGeometry.Edge.Start : BarGeometry.Edge.End) : ((p.barOrientation === BarGeometry.Orientation.Horizontal && p.barEdge === BarGeometry.Edge.End) ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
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
        // Waterdrop/drawer-style anim flattening: the across extent is front-loaded
        // by the fuse bleed and clamped at the rest footprint, so the connected card
        // lands full before the animation ends (and never overshoots it) — the union
        // finishes the join instead of the card still growing.
        const acrossWidth = Math.min(p.popupWidth, (p.popupWidth + filletSize) * p.contentSpatialProgress)
        const acrossHeight = Math.min(p.contentHeight, (p.contentHeight + filletSize) * p.contentSpatialProgress)
        const flareLeft = orientation === BlobFieldShapes.Horizontal && (p.isLeft || p.doubleRoundedCorners)
        const flareRight = orientation === BlobFieldShapes.Horizontal && (p.isRight || p.doubleRoundedCorners)
        const flareTop = orientation === BlobFieldShapes.Vertical && (p.isDockedBottom || p.doubleRoundedCorners)
        const flareBottom = orientation === BlobFieldShapes.Vertical && (p.isDockedTop || p.doubleRoundedCorners)
        const bodyX = orientation === BlobFieldShapes.Vertical ? (edge === BarGeometry.Edge.Start ? 0 : Math.max(0, width - acrossWidth)) : (flareLeft ? filletSize : 0)
        const bodyY = orientation === BlobFieldShapes.Vertical ? (flareTop ? filletSize : 0) : (edge === BarGeometry.Edge.End ? Math.max(0, height - acrossHeight) : 0)
        const bodyWidth = orientation === BlobFieldShapes.Vertical ? acrossWidth : (width - bodyX - (flareRight ? filletSize : 0))
        const bodyHeight = orientation === BlobFieldShapes.Vertical ? Math.max(0, height - bodyY - (flareBottom ? filletSize : 0)) : acrossHeight
        const fuseScale = Math.min(1, Math.min(bodyWidth, bodyHeight) / Math.max(1, filletSize / 2))
        // Melt into the bar section it grew from; the frame is the always-valid
        // fallback (hugging mode has no bar shapes — the bar IS the ring).
        const joins = p.isLeft ? ["barLeft", "frame"] : p.isRight ? ["barRight", "frame"] : ["barMiddle", "frame"]
        return [
            {
                id: "popout",
                x: root.x + bodyX,
                y: root.y + bodyY,
                width: Math.max(0, bodyWidth),
                height: Math.max(0, bodyHeight),
                corners: corners,
                joins: joins,
                fuse: filletSize * fuseScale,
                material: root.barConnected ? 0 : 1
            }
        ]
    }

    visible: hasOverlay
    opacity: root.chromeOpacity
    x: hasOverlay ? activeOverlay.bgX : 0
    y: hasOverlay ? activeOverlay.bgY : 0
    width: hasOverlay ? activeOverlay.bgWidth : 0
    height: hasOverlay ? activeOverlay.bgHeight : 0

    // Floating-mode card (single rectangle)
    Rectangle {
        visible: root.hasOverlay && !root.activeOverlay.isConnected
        anchors.fill: parent
        radius: Theming.radiusLg
        color: Theming.surface
    }
}
