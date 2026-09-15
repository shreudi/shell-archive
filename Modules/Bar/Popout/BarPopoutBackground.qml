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
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar

    // Clip so the rounded corners also clip during the close animation
    clip: true
    visible: hasOverlay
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
        readonly property var popout: root.activeOverlay
        readonly property real filletSize: popout ? popout.roundedCornerRadius : 0
        // Height eaten by the hugging-mode outer bottom corner as it grows in
        readonly property real bottomInset: popout ? popout.bottomCornerSize * popout.contentSpatialProgress : 0
        readonly property bool flareLeft: !!popout && (popout.isRight || popout.doubleRoundedCorners)
        readonly property bool flareRight: !!popout && (popout.isLeft || popout.doubleRoundedCorners)
        // Body x: inset one fillet radius when the left side connects with a concave corner
        readonly property real bodyX: connectedBg.flareLeft ? connectedBg.filletSize : 0

        visible: root.hasOverlay && root.activeOverlay.isConnected
        anchors.fill: parent

        MatusHugCard {
            anchors.fill: parent
            color: Theming.surface
            connectTop: true
            bodyX: connectedBg.bodyX
            bodyWidth: parent.width - connectedBg.bodyX - (connectedBg.flareRight ? connectedBg.filletSize : 0)
            bodyHeight: parent.height - connectedBg.bottomInset
            bottomLeftRadius: (connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            bottomRightRadius: (connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            fillets: {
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
                        "corner": RoundCorner.CornerEnum.TopRight
                    });
                if (connectedBg.flareRight)
                    fs.push({
                        "x": width - r,
                        "y": 0,
                        "size": r,
                        "corner": RoundCorner.CornerEnum.TopLeft
                    });
                // Extra concave fillets for hugging mode, flaring the outer
                // bottom corner into the frame ring as it grows in.
                if (p.isRight && p.isBarHugging)
                    fs.push({
                        "x": width - r,
                        "y": parent.height - connectedBg.bottomInset,
                        "size": r,
                        "corner": RoundCorner.CornerEnum.TopRight
                    });
                if (p.isLeft && p.isBarHugging)
                    fs.push({
                        "x": 0,
                        "y": parent.height - connectedBg.bottomInset,
                        "size": r,
                        "corner": RoundCorner.CornerEnum.TopLeft
                    });
                return fs;
            }
        }
    }
}
