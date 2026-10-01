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
        readonly property real filletSize: popout ? popout.roundedCornerRadius : 0
        readonly property bool flareLeft: !!popout && (popout.isRight || popout.doubleRoundedCorners)
        readonly property bool flareRight: !!popout && (popout.isLeft || popout.doubleRoundedCorners)
        // Body x: inset one fillet radius when the left side connects with a concave corner
        readonly property real bodyX: connectedBg.flareLeft ? connectedBg.filletSize : 0
        // Height eaten by the hugging-mode outer bottom corner as it grows in
        readonly property real bottomInset: popout ? popout.bottomCornerSize * popout.contentSpatialProgress : 0
        readonly property real bodyHeight: Math.max(0, connectedBg.height - connectedBg.bottomInset)
        // Chrome follows the bar: bezel black only when the bar itself is connected
        readonly property color chromeColor: root.barConnected ? Theming.connectedSurface : Theming.surface

        visible: root.hasOverlay && root.activeOverlay.isConnected
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: connectedBg.chromeColor
            connectTop: true
            connectLeft: connectedBg.flareLeft
            connectRight: connectedBg.flareRight
            bodyX: connectedBg.bodyX
            bodyWidth: parent.width - connectedBg.bodyX - (connectedBg.flareRight ? connectedBg.filletSize : 0)
            bodyHeight: connectedBg.bodyHeight
            bottomLeftRadius: (connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            bottomRightRadius: (connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            fillets: {
                // Top concave corners connecting to the bar (static positions)
                const p = connectedBg.popout;
                if (!p)
                    return [];
                const r = connectedBg.filletSize;
                const fs = [];
                if (connectedBg.flareLeft)
                    fs.push({
                        "x": 0,
                        "y": 0,
                        "size": r,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    });
                if (connectedBg.flareRight)
                    fs.push({
                        "x": parent.width - r,
                        "y": 0,
                        "size": r,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    });
                return fs;
            }
        }

        // Extra concave corner for Hugging mode: bottom-left corner when anchored to left section
        RoundCorner {
            visible: !!connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isBarHugging
            x: 0
            y: connectedBg.bodyHeight
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: RoundCorner.CornerEnum.TopLeft
            color: connectedBg.chromeColor
        }

        // Extra concave corner for Hugging mode: bottom-right corner when anchored to right section
        RoundCorner {
            visible: !!connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isBarHugging
            x: connectedBg.width - connectedBg.filletSize
            y: connectedBg.bodyHeight
            width: connectedBg.filletSize
            height: connectedBg.filletSize
            implicitSize: connectedBg.filletSize
            corner: RoundCorner.CornerEnum.TopRight
            color: connectedBg.chromeColor
        }
    }
}
