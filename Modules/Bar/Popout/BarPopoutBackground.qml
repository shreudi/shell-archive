pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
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
        color: Theming.surfaceContainer
    }

    // Connected-mode card (ClippingRectangle body flanked by RoundCorners)
    Item {
        id: connectedBg

        // --- Derived Overlay Geometry ---
        readonly property var popout: root.activeOverlay
        // Height eaten by the hugging-mode outer bottom corner as it grows in
        readonly property real bottomInset: popout ? popout.bottomCornerSize * popout.contentSpatialProgress : 0
        // Body x: inset one rounded corner radius when the left side connects with a concave corner
        readonly property real bodyX: popout && (popout.isRight || popout.doubleRoundedCorners) ? popout.roundedCornerRadius - 1 : 0

        visible: root.hasOverlay && root.activeOverlay.isConnected
        anchors.fill: parent

        ClippingRectangle {
            x: connectedBg.bodyX
            y: 0
            width: connectedBg.popout ? (connectedBg.popout.popupWidth + (connectedBg.popout.doubleRoundedCorners ? 2 : ((connectedBg.popout.isRight || connectedBg.popout.isLeft) ? 1 : 0)) + (connectedBg.popout.tuckRight ? 1 : 0)) : 0
            height: connectedBg.height - connectedBg.bottomInset
            color: Theming.surface
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: (connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
            bottomRightRadius: (connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isBarHugging) ? 0 : Theming.radiusLg
        }

        // Left concave rounded corner connecting to the bar
        RoundCorner {
            visible: !!connectedBg.popout && (connectedBg.popout.isRight || connectedBg.popout.doubleRoundedCorners)
            x: 0
            y: 0
            implicitSize: connectedBg.popout ? connectedBg.popout.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopRight
            color: Theming.surface
        }

        // Right concave rounded corner connecting to the bar
        RoundCorner {
            visible: !!connectedBg.popout && (connectedBg.popout.isLeft || connectedBg.popout.doubleRoundedCorners)
            // tuckLeft shifts the whole bg item 1px into the frame, so this rounded corner
            // (which must stay aligned with the content's right edge) re-aligns +1.
            x: connectedBg.popout ? (connectedBg.popout.doubleRoundedCorners ? connectedBg.popout.popupWidth + connectedBg.popout.roundedCornerRadius : connectedBg.popout.popupWidth + (connectedBg.popout.tuckLeft ? 1 : 0)) : 0
            y: 0
            implicitSize: connectedBg.popout ? connectedBg.popout.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopLeft
            color: Theming.surface
        }

        // -- Extra Rounded Corners for Hugging mode --
        // For if on right section, extra round corner on bottom right
        RoundCorner {
            visible: !!connectedBg.popout && connectedBg.popout.isRight && connectedBg.popout.isBarHugging
            // tuckRight extends the body 1px into the frame — keep this rounded corner flush with the body's right edge.
            x: connectedBg.popout ? (connectedBg.popout.doubleRoundedCorners ? connectedBg.popout.popupWidth + connectedBg.popout.roundedCornerRadius : connectedBg.popout.popupWidth + (connectedBg.popout.tuckRight ? 1 : 0)) : 0
            y: connectedBg.height - connectedBg.bottomInset
            implicitSize: connectedBg.popout ? connectedBg.popout.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopRight
            color: Theming.surface
        }

        // For if on left section, extra round corner on bottom left
        RoundCorner {
            visible: !!connectedBg.popout && connectedBg.popout.isLeft && connectedBg.popout.isBarHugging
            x: connectedBg.bodyX
            y: connectedBg.height - connectedBg.bottomInset
            implicitSize: connectedBg.popout ? connectedBg.popout.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopLeft
            color: Theming.surface
        }
    }
}
