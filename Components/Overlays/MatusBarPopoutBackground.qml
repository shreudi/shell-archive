pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Background of the active bar popout (see MatusBarPopout for the two-part
// render contract). Reads the active popout from MatusOverlays.activeOverlay
// and re-implements its connected-mode corner geometry (body + corner blobs +
// tuck seams) so it renders inside the unified shellBackground layer, sharing
// one blur/shadow sample with the frame ring, bar, and dock backgrounds.
Item {
    id: root

    readonly property var activeOverlay: MatusOverlays.activeOverlay
    // Popouts only load on the primary screen (overlaysLoader gate);
    // hasBar is false on secondary monitors, preventing ghost backgrounds.
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar

    // --- Public API ---
    property bool hasBar: false

    visible: hasOverlay
    // make sure to clip so the rounded corner also get clipped on close anim
    clip: true
    x: hasOverlay ? activeOverlay.bgX : 0
    y: hasOverlay ? activeOverlay.bgY : 0
    width: hasOverlay ? activeOverlay.bgWidth : 0
    height: hasOverlay ? activeOverlay.bgHeight : 0

    Rectangle {
        visible: root.hasOverlay && !root.activeOverlay.isConnected
        anchors.fill: parent
        radius: Theming.radiusLg
        color: Theming.surfaceContainer
    }

    // Expose activeOverlay one level down: the ClippingRectangle/RoundCorner
    // children reference parent.activeOverlay, but without this alias their
    // parent is *this* Item (which otherwise has no activeOverlay property,
    // resolving to undefined → ClippingRectangle width collapses to 0).
    Item {
        id: connectedOverlayBg

        readonly property var activeOverlay: root.activeOverlay

        visible: root.hasOverlay && root.activeOverlay.isConnected
        anchors.fill: parent

        ClippingRectangle {
            x: (parent.activeOverlay && (parent.activeOverlay.isRight || parent.activeOverlay.doubleRoundedCorners)) ? parent.activeOverlay.roundedCornerRadius - 1 : 0
            y: 0
            width: parent.activeOverlay ? (parent.activeOverlay.popupWidth + (parent.activeOverlay.doubleRoundedCorners ? 2 : ((parent.activeOverlay.isRight || parent.activeOverlay.isLeft) ? 1 : 0)) + (parent.activeOverlay.tuckRight ? 1 : 0)) : 0
            height: parent.height - (parent.activeOverlay ? parent.activeOverlay.bottomCornerSize * parent.activeOverlay.contentSpatialProgress : 0)
            color: Theming.surface
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: (parent.activeOverlay && parent.activeOverlay.isLeft && parent.activeOverlay.isBarHugging) ? 0 : Theming.radiusLg
            bottomRightRadius: (parent.activeOverlay && parent.activeOverlay.isRight && parent.activeOverlay.isBarHugging) ? 0 : Theming.radiusLg
        }

        RoundCorner {
            visible: !!parent.activeOverlay && (parent.activeOverlay.isRight || parent.activeOverlay.doubleRoundedCorners)
            x: 0
            y: 0
            implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopRight
            color: Theming.surface
        }

        RoundCorner {
            visible: !!parent.activeOverlay && (parent.activeOverlay.isLeft || parent.activeOverlay.doubleRoundedCorners)
            // tuckLeft shifts the whole bg item 1px into the frame, so this blob
            // (which must stay aligned with the content's right edge) re-aligns +1.
            x: parent.activeOverlay ? (parent.activeOverlay.doubleRoundedCorners ? parent.activeOverlay.popupWidth + parent.activeOverlay.roundedCornerRadius : parent.activeOverlay.popupWidth + (parent.activeOverlay.tuckLeft ? 1 : 0)) : 0
            y: 0
            implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopLeft
            color: Theming.surface
        }

        RoundCorner {
            visible: !!parent.activeOverlay && parent.activeOverlay.isRight && parent.activeOverlay.isBarHugging
            // tuckRight extends the body 1px into the frame — keep this bulge flush with the body's right edge.
            x: parent.activeOverlay ? (parent.activeOverlay.doubleRoundedCorners ? parent.activeOverlay.popupWidth + parent.activeOverlay.roundedCornerRadius : parent.activeOverlay.popupWidth + (parent.activeOverlay.tuckRight ? 1 : 0)) : 0
            y: parent.height - (parent.activeOverlay ? parent.activeOverlay.bottomCornerSize * parent.activeOverlay.contentSpatialProgress : 0)
            implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopRight
            color: Theming.surface
        }

        RoundCorner {
            visible: !!parent.activeOverlay && parent.activeOverlay.isLeft && parent.activeOverlay.isBarHugging
            x: (parent.activeOverlay && (parent.activeOverlay.isRight || parent.activeOverlay.doubleRoundedCorners)) ? parent.activeOverlay.roundedCornerRadius - 1 : 0
            y: parent.height - (parent.activeOverlay ? parent.activeOverlay.bottomCornerSize * parent.activeOverlay.contentSpatialProgress : 0)
            implicitSize: parent.activeOverlay ? parent.activeOverlay.roundedCornerRadius : 0
            corner: RoundCorner.CornerEnum.TopLeft
            color: Theming.surface
        }
    }
}
