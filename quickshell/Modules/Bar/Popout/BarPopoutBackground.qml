pragma ComponentBehavior: Bound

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
        const orientation = p.isSideOpen ? 1 : 0
        const edge = p.isSideOpen ? ((p.barOrientation === BarGeometry.Orientation.Vertical && p.barEdge === BarGeometry.Edge.Start) ? 0 : 1) : ((p.barOrientation === BarGeometry.Orientation.Horizontal && p.barEdge === BarGeometry.Edge.End) ? 1 : 0)
        const lg = Theming.radiusLg
        const hugging = p.isHugging
        const corners = orientation === 1 ? (edge === 0 ? {
                tl: 0,
                bl: 0,
                tr: (p.isDockedTop && hugging) ? 0 : lg,
                br: (p.isDockedBottom && hugging) ? 0 : lg
            } : {
                tr: 0,
                br: 0,
                tl: (p.isDockedTop && hugging) ? 0 : lg,
                bl: (p.isDockedBottom && hugging) ? 0 : lg
            }) : (edge === 0 ? {
                tl: 0,
                tr: 0,
                bl: (p.isLeft && hugging) ? 0 : lg,
                br: (p.isRight && hugging) ? 0 : lg
            } : {
                bl: 0,
                br: 0,
                tl: (p.isLeft && hugging) ? 0 : lg,
                tr: (p.isRight && hugging) ? 0 : lg
            })
        const filletSize = p.roundedCornerRadius
        const flareLeft = orientation === 0 && (p.isLeft || p.doubleRoundedCorners)
        const flareRight = orientation === 0 && (p.isRight || p.doubleRoundedCorners)
        const flareTop = orientation === 1 && (p.isDockedBottom || p.doubleRoundedCorners)
        const flareBottom = orientation === 1 && (p.isDockedTop || p.doubleRoundedCorners)
        const bodyX = orientation === 1 ? (edge === 0 ? 0 : p.sideCornerSize) : (flareLeft ? filletSize : 0)
        const bottomInset = p.bottomCornerSize * p.contentSpatialProgress
        const bodyY = orientation === 1 ? (flareTop ? filletSize : 0) : (edge === 1 ? bottomInset : 0)
        const bodyWidth = orientation === 1 ? (width - bodyX - (edge === 0 ? p.sideCornerSize : 0)) : (width - bodyX - (flareRight ? filletSize : 0))
        const bodyHeight = orientation === 1 ? Math.max(0, height - bodyY - (flareBottom ? filletSize : 0)) : Math.max(0, height - bottomInset)
        // The connected 1px tuck must not keep the join bulb alive after the body collapses.
        const fuseWidth = Math.max(0, bodyWidth - (p.isConnected ? 1 : 0))
        const fuseHeight = Math.max(0, bodyHeight - (p.isConnected ? 1 : 0))
        const fuseScale = Math.min(1, Math.min(fuseWidth, fuseHeight) / Math.max(1, filletSize / 2))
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

    // Clip so the rounded corners also clip during the close animation
    clip: true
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
