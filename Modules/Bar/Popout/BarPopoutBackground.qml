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
        readonly property bool flareLeft: !!popout && (popout.isRight || popout.doubleRoundedCorners)
        readonly property bool flareRight: !!popout && (popout.isLeft || popout.doubleRoundedCorners)
        // Body x: inset one fillet radius when the left side connects with a concave corner
        readonly property real bodyX: connectedBg.flareLeft ? connectedBg.filletSize : 0

        visible: root.hasOverlay && root.activeOverlay.isConnected
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: popout ? (popout.contentHeight + (popout.hasBottomCorner ? popout.bottomCornerSize : 0) + 1) : 0

        MatusConcavedRect {
            anchors.fill: parent
            color: Theming.surface
            connectTop: true
            connectLeft: connectedBg.flareLeft
            connectRight: connectedBg.flareRight
            bodyX: connectedBg.bodyX
            bodyWidth: parent.width - connectedBg.bodyX - (connectedBg.flareRight ? connectedBg.filletSize : 0)
            bodyHeight: connectedBg.popout ? (connectedBg.popout.contentHeight + 1) : 0
            bottomLeftRadius: (connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            bottomRightRadius: (connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            fillets: {
                // In Normal connected popout two RoundCorner left and right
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
                // In Hugging mode add one extra RoundCorner below the popout
                if (p.isRight && p.isBarHugging)
                    fs.push({
                        "x": parent.width - r,
                        "y": p.contentHeight + 1,
                        "size": r,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    });
                if (p.isLeft && p.isBarHugging)
                    fs.push({
                        "x": 0,
                        "y": p.contentHeight + 1,
                        "size": r,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    });
                return fs;
            }
        }
    }
}
