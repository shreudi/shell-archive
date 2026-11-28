pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar

// Background shell shape of the bar popout.
Item {
    id: root

    // --- Public API ---
    property bool hasBar: false

    // --- Active Overlay State ---
    // Popouts only load on the primary screen (overlaysLoader gate);
    readonly property var activeOverlay: MatusOverlays.activeOverlay
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar && activeOverlay.isPopout === true
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    // Chrome fade follows the bar: bezel-opaque only when the bar itself is connected
    // (local 1 = fade applied once by the shellBackground layer, avoiding junction seams)
    readonly property real chromeOpacity: (root.hasOverlay && root.activeOverlay.isConnected && root.barConnected) ? 1 : Theming.floatSurfaceOpacity

    // Blob-field feeder (connected popouts behind blobChrome): the body rect with
    // docked-edge corners at 0 and open corners at radiusLg — the union with the
    // bar shape / frame ring replaces the concave flare fillets and the hugging
    // extra RoundCorners. Float popouts stay on the plain Rectangle.
    readonly property var fieldShapes: {
        const p = root.hasOverlay ? root.activeOverlay : null
        if (!MatusConfig.appearance.blobChrome || !p || !p.isConnected || !root.barConnected)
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
                fuse: filletSize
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

    // Connected-mode card (single SDF silhouette: body + concave flare fillets)
    Item {
        id: connectedBg

        // --- Derived Overlay Geometry ---
        // Fillets key on the opening direction, not the raw bar position:
        // side-open (vertical) versus top/bottom (horizontal), and start versus
        // end edge. An edge-anchored dashboard on a vertical bar opens
        // top-center, so it keys horizontal. Mirrors BarGeometry values.
        readonly property var popout: root.hasOverlay ? root.activeOverlay : null
        readonly property bool isSideOpen: popout ? popout.isSideOpen : false
        readonly property int orientation: isSideOpen ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal
        readonly property int edge: popout ? (isSideOpen ? ((popout.barOrientation === BarGeometry.Orientation.Vertical && popout.barEdge === BarGeometry.Edge.Start) ? BarGeometry.Edge.Start : BarGeometry.Edge.End) : ((popout.barOrientation === BarGeometry.Orientation.Horizontal && popout.barEdge === BarGeometry.Edge.End) ? BarGeometry.Edge.End : BarGeometry.Edge.Start)) : BarGeometry.Edge.Start
        readonly property real filletSize: popout ? popout.roundedCornerRadius : 0
        readonly property bool flareLeft: orientation === 0 && !!popout && (popout.isRight || popout.doubleRoundedCorners)
        readonly property bool flareRight: orientation === 0 && !!popout && (popout.isLeft || popout.doubleRoundedCorners)
        readonly property bool flareTop: orientation === 1 && !!popout && (popout.isDockedBottom || popout.doubleRoundedCorners)
        readonly property bool flareBottom: orientation === 1 && !!popout && (popout.isDockedTop || popout.doubleRoundedCorners)
        // Body x: inset one fillet radius when the left side connects with a concave corner.
        // Side-open: inset on the far side by sideCornerSize so the docked extra
        // corner disc has a strip outside the body (horizontal mirror).
        readonly property real bodyX: orientation === 1 ? (edge === 0 ? 0 : (popout ? popout.sideCornerSize : 0)) : (flareLeft ? filletSize : 0)
        readonly property real bodyY: orientation === 1 ? (flareTop ? filletSize : 0) : (edge === 1 ? bottomInset : 0)
        // Height eaten by the hugging-mode outer corner as it grows in
        readonly property real bottomInset: popout ? popout.bottomCornerSize * popout.contentSpatialProgress : 0
        readonly property real bodyHeight: orientation === 1 ? Math.max(0, height - bodyY - (flareBottom ? filletSize : 0)) : Math.max(0, height - bottomInset)
        // Chrome follows the bar: bezel black only when the bar itself is connected
        readonly property color chromeColor: root.barConnected ? Theming.connectedSurface : Theming.surface

        visible: root.hasOverlay && root.activeOverlay.isConnected && !(MatusConfig.appearance.blobChrome && root.barConnected)
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: connectedBg.chromeColor
            connectTop: connectedBg.orientation === 1 ? false : connectedBg.edge === 0
            connectBottom: connectedBg.orientation === 1 ? false : connectedBg.edge === 1
            connectLeft: connectedBg.orientation === 1 ? connectedBg.edge === 0 : connectedBg.flareLeft
            connectRight: connectedBg.orientation === 1 ? connectedBg.edge === 1 : connectedBg.flareRight
            bodyX: connectedBg.bodyX
            bodyY: connectedBg.bodyY
            bodyWidth: connectedBg.orientation === 1 ? (parent.width - connectedBg.bodyX - (connectedBg.edge === 0 ? (connectedBg.popout ? connectedBg.popout.sideCornerSize : 0) : 0)) : (parent.width - connectedBg.bodyX - (connectedBg.flareRight ? connectedBg.filletSize : 0))
            bodyHeight: connectedBg.bodyHeight
            topLeftRadius: connectedBg.orientation === 1 ? (connectedBg.edge === 0 ? 0 : ((connectedBg.popout && connectedBg.popout.isDockedTop && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg)) : (connectedBg.edge === 1 ? ((connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            topRightRadius: connectedBg.orientation === 1 ? (connectedBg.edge === 0 ? ((connectedBg.popout && connectedBg.popout.isDockedTop && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0) : (connectedBg.edge === 1 ? ((connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            bottomLeftRadius: connectedBg.orientation === 1 ? (connectedBg.edge === 0 ? 0 : ((connectedBg.popout && connectedBg.popout.isDockedBottom && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg)) : (connectedBg.edge === 0 ? ((connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            bottomRightRadius: connectedBg.orientation === 1 ? (connectedBg.edge === 0 ? ((connectedBg.popout && connectedBg.popout.isDockedBottom && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0) : (connectedBg.edge === 0 ? ((connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            fillets: {
                const p = connectedBg.popout
                if (!p)
                    return []
                if (connectedBg.orientation === 1) {
                    const r = connectedBg.filletSize
                    const fs = []
                    const fx = connectedBg.edge === 0 ? 0 : (parent.width - r)
                    if (connectedBg.flareTop)
                        fs.push({
                            "x": fx,
                            "y": 0,
                            "size": r,
                            "corner": connectedBg.edge === 0 ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        })
                    if (connectedBg.flareBottom)
                        fs.push({
                            "x": fx,
                            "y": parent.height - r,
                            "size": r,
                            "corner": connectedBg.edge === 0 ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        })
                    return fs
                }
                const r = connectedBg.filletSize
                const fs = []
                if (connectedBg.edge === 0) {
                    // Top concave corners connecting to top bar (static positions)
                    if (connectedBg.flareLeft)
                        fs.push({
                            "x": 0,
                            "y": 0,
                            "size": r,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        })
                    if (connectedBg.flareRight)
                        fs.push({
                            "x": parent.width - r,
                            "y": 0,
                            "size": r,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        })
                } else {
                    // Bottom concave corners connecting to bottom bar
                    if (connectedBg.flareLeft)
                        fs.push({
                            "x": 0,
                            "y": parent.height - r,
                            "size": r,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        })
                    if (connectedBg.flareRight)
                        fs.push({
                            "x": parent.width - r,
                            "y": parent.height - r,
                            "size": r,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        })
                }
                return fs
            }
        }

        // Extra concave corner for Hugging mode: side corner when anchored to left section
        RoundCorner {
            visible: connectedBg.orientation === 0 && !!connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isHugging
            x: 0
            y: connectedBg.edge === 1 ? 0 : connectedBg.bodyHeight
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.edge === 1 ? RoundCorner.CornerEnum.BottomLeft : RoundCorner.CornerEnum.TopLeft
            color: connectedBg.chromeColor
        }

        // Extra concave corner for Hugging mode: side corner when anchored to right section
        RoundCorner {
            visible: connectedBg.orientation === 0 && !!connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isHugging
            x: connectedBg.width - connectedBg.filletSize
            y: connectedBg.edge === 1 ? 0 : connectedBg.bodyHeight
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.edge === 1 ? RoundCorner.CornerEnum.BottomRight : RoundCorner.CornerEnum.TopRight
            color: connectedBg.chromeColor
        }

        // Extra concave corner for Hugging mode (side-open): far-side corner when
        // docked to the top/bottom screen edge — vertical mirror of the
        // hasBottomCorner extras above (hasSideCorner in BarPopout).
        RoundCorner {
            visible: connectedBg.orientation === 1 && !!connectedBg.popout && connectedBg.popout.isDockedTop && connectedBg.popout.isHugging
            x: connectedBg.edge === 0 ? connectedBg.width - connectedBg.filletSize : 0
            y: 0
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.edge === 0 ? RoundCorner.CornerEnum.TopLeft : RoundCorner.CornerEnum.TopRight
            color: connectedBg.chromeColor
        }

        RoundCorner {
            visible: connectedBg.orientation === 1 && !!connectedBg.popout && connectedBg.popout.isDockedBottom && connectedBg.popout.isHugging
            x: connectedBg.edge === 0 ? connectedBg.width - connectedBg.filletSize : 0
            y: connectedBg.height - connectedBg.filletSize
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.edge === 0 ? RoundCorner.CornerEnum.BottomLeft : RoundCorner.CornerEnum.BottomRight
            color: connectedBg.chromeColor
        }
    }
}
