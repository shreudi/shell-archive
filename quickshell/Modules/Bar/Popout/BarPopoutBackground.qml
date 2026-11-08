pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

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
        readonly property var popout: root.hasOverlay ? root.activeOverlay : null
        readonly property bool isBottom: popout ? popout.isBottom : (MatusConfig.bar.position === "bottom")
        readonly property bool isVertical: popout ? popout.isSideOpen : false
        readonly property bool isLeftBar: popout ? popout.isLeftBar : false
        readonly property real filletSize: popout ? popout.roundedCornerRadius : 0
        readonly property bool flareLeft: !isVertical && !!popout && (popout.isRight || popout.doubleRoundedCorners)
        readonly property bool flareRight: !isVertical && !!popout && (popout.isLeft || popout.doubleRoundedCorners)
        readonly property bool flareTop: isVertical && !!popout && (popout.isDockedBottom || popout.doubleRoundedCorners)
        readonly property bool flareBottom: isVertical && !!popout && (popout.isDockedTop || popout.doubleRoundedCorners)
        // Body x: inset one fillet radius when the left side connects with a concave corner.
        // Side-open: inset on the far side by sideCornerSize so the docked extra
        // corner disc has a strip outside the body (horizontal mirror).
        readonly property real bodyX: isVertical ? (connectedBg.isLeftBar ? 0 : (connectedBg.popout ? connectedBg.popout.sideCornerSize : 0)) : (connectedBg.flareLeft ? connectedBg.filletSize : 0)
        readonly property real bodyY: isVertical ? (connectedBg.flareTop ? connectedBg.filletSize : 0) : (isBottom ? bottomInset : 0)
        // Height eaten by the hugging-mode outer corner as it grows in
        readonly property real bottomInset: popout ? popout.bottomCornerSize * popout.contentSpatialProgress : 0
        readonly property real bodyHeight: isVertical ? Math.max(0, connectedBg.height - connectedBg.bodyY - (connectedBg.flareBottom ? connectedBg.filletSize : 0)) : Math.max(0, connectedBg.height - connectedBg.bottomInset)
        // Chrome follows the bar: bezel black only when the bar itself is connected
        readonly property color chromeColor: root.barConnected ? Theming.connectedSurface : Theming.surface

        visible: root.hasOverlay && root.activeOverlay.isConnected
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: connectedBg.chromeColor
            connectTop: connectedBg.isVertical ? false : !connectedBg.isBottom
            connectBottom: connectedBg.isVertical ? false : connectedBg.isBottom
            connectLeft: connectedBg.isVertical ? connectedBg.isLeftBar : connectedBg.flareLeft
            connectRight: connectedBg.isVertical ? !connectedBg.isLeftBar : connectedBg.flareRight
            bodyX: connectedBg.bodyX
            bodyY: connectedBg.bodyY
            bodyWidth: connectedBg.isVertical ? (parent.width - connectedBg.bodyX - (connectedBg.isLeftBar ? (connectedBg.popout ? connectedBg.popout.sideCornerSize : 0) : 0)) : (parent.width - connectedBg.bodyX - (connectedBg.flareRight ? connectedBg.filletSize : 0))
            bodyHeight: connectedBg.bodyHeight
            topLeftRadius: connectedBg.isVertical ? (connectedBg.isLeftBar ? 0 : ((connectedBg.popout && connectedBg.popout.isDockedTop && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg)) : (connectedBg.isBottom ? ((connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            topRightRadius: connectedBg.isVertical ? (connectedBg.isLeftBar ? ((connectedBg.popout && connectedBg.popout.isDockedTop && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0) : (connectedBg.isBottom ? ((connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            bottomLeftRadius: connectedBg.isVertical ? (connectedBg.isLeftBar ? 0 : ((connectedBg.popout && connectedBg.popout.isDockedBottom && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg)) : (!connectedBg.isBottom ? ((connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            bottomRightRadius: connectedBg.isVertical ? (connectedBg.isLeftBar ? ((connectedBg.popout && connectedBg.popout.isDockedBottom && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0) : (!connectedBg.isBottom ? ((connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isHugging) ? 0 : Theming.radiusLg) : 0)
            fillets: {
                const p = connectedBg.popout
                if (!p)
                    return []
                if (connectedBg.isVertical) {
                    const r = connectedBg.filletSize
                    const fs = []
                    const fx = connectedBg.isLeftBar ? 0 : (parent.width - r)
                    if (connectedBg.flareTop)
                        fs.push({
                            "x": fx,
                            "y": 0,
                            "size": r,
                            "corner": connectedBg.isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        })
                    if (connectedBg.flareBottom)
                        fs.push({
                            "x": fx,
                            "y": parent.height - r,
                            "size": r,
                            "corner": connectedBg.isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        })
                    return fs
                }
                const r = connectedBg.filletSize
                const fs = []
                if (!connectedBg.isBottom) {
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
            visible: !connectedBg.isVertical && !!connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isHugging
            x: 0
            y: connectedBg.isBottom ? 0 : connectedBg.bodyHeight
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.isBottom ? RoundCorner.CornerEnum.BottomLeft : RoundCorner.CornerEnum.TopLeft
            color: connectedBg.chromeColor
        }

        // Extra concave corner for Hugging mode: side corner when anchored to right section
        RoundCorner {
            visible: !connectedBg.isVertical && !!connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isHugging
            x: connectedBg.width - connectedBg.filletSize
            y: connectedBg.isBottom ? 0 : connectedBg.bodyHeight
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.isBottom ? RoundCorner.CornerEnum.BottomRight : RoundCorner.CornerEnum.TopRight
            color: connectedBg.chromeColor
        }

        // Extra concave corner for Hugging mode (side-open): far-side corner when
        // docked to the top/bottom screen edge — vertical mirror of the
        // hasBottomCorner extras above (hasSideCorner in BarPopout).
        RoundCorner {
            visible: connectedBg.isVertical && !!connectedBg.popout && connectedBg.popout.isDockedTop && connectedBg.popout.isHugging
            x: connectedBg.isLeftBar ? connectedBg.width - connectedBg.filletSize : 0
            y: 0
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.isLeftBar ? RoundCorner.CornerEnum.TopLeft : RoundCorner.CornerEnum.TopRight
            color: connectedBg.chromeColor
        }

        RoundCorner {
            visible: connectedBg.isVertical && !!connectedBg.popout && connectedBg.popout.isDockedBottom && connectedBg.popout.isHugging
            x: connectedBg.isLeftBar ? connectedBg.width - connectedBg.filletSize : 0
            y: connectedBg.height - connectedBg.filletSize
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: connectedBg.isLeftBar ? RoundCorner.CornerEnum.BottomLeft : RoundCorner.CornerEnum.BottomRight
            color: connectedBg.chromeColor
        }
    }
}
