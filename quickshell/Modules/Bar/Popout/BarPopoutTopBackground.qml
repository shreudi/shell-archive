pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import "../../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core
import qs.Modules.Bar

// Background shell shape of the top-edge popout (vertical-bar Dashboard,
// BarPopout.PositionMode.EdgeAnchoredTop). It hangs off the screen's top edge,
// never off the bar, so it has its own feeder instead of riding
// BarPopoutBackground's bar-relative join and dent logic.
// Connected: body rect joins the frame ring, or a synthetic off-screen edge
// strip when there is no ring (float/transparent bar, fullscreen) — the
// island/drawer pattern, so the flare survives without a frame.
// Float: plain rounded card.
Item {
    id: root

    property bool hasBar: false
    property bool frameActive: false

    readonly property var activeOverlay: MatusOverlays.activeOverlay
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar && activeOverlay.isPopout === true && activeOverlay.isEdgeAnchored === true
    readonly property var _popout: root.hasOverlay ? root.activeOverlay : null
    // The slap can outlive activeOverlay (another overlay opened mid-close).
    readonly property var _dentPopout: {
        const closing = MatusOverlays.closingPopout
        if (closing && closing.isPopout === true && closing.isEdgeAnchored === true)
            return closing
        return root._popout
    }
    // Jelly across extent in px (the popout always grows down from the top edge).
    readonly property real _across: root._popout ? BlobJelly.jellyExtent(_popout.contentHeight, _popout.roundedCornerRadius, _popout.contentSpatialProgress) : 0
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"

    // Blob-field feeder: body hangs from the top edge (bezel-side corners 0,
    // free corners radiusLg) and fuses with the frame, or with the edge strip
    // when the ring is absent. Fuse depth is the popout's bulge size.
    readonly property var fieldFeed: ({
            shapes: (() => {
                    const p = root._popout
                    if (!p || !p.isConnected || root._across <= 0)
                        return []
                    const fillet = p.roundedCornerRadius
                    const material = root.barConnected ? 0 : 1
                    // Body footprint is the popup itself; connectionPadding only gives the flares room.
                    const bodyX = root.x + (p.doubleRoundedCorners ? fillet : 0)
                    const bodyY = root.frameActive ? root.y : 0
                    const bodyWidth = p.popupWidth
                    const bodyAcross = root._across + (root.frameActive ? 0 : root.y)
                    const fuseScale = BlobJelly.fuseScale(Math.min(bodyWidth, bodyAcross), fillet)
                    // Full width through the whole close (user-approved): no perpendicular
                    // area-preserve squash — only the across axis collapses toward the edge.
                    const body = BlobJelly.rectFor(Qt.rect(bodyX, bodyY, bodyWidth, bodyAcross), true, p.stretch, true, false)
                    const shapes = [BlobFieldShapes.bodyShape("popoutTop", body, BlobFieldShapes.edgeCorners(BlobFieldShapes.Horizontal, true, Theming.radiusLg), {
                            joins: root.frameActive ? "frame" : "popoutTopEdge",
                            fuse: fillet * fuseScale,
                            material: material
                        })]
                    if (!root.frameActive) {
                        const winW = p.bar && p.bar.geometry ? p.bar.geometry.windowWidth : 0
                        shapes.push(BlobFieldShapes.edgeShape("popoutTopEdge", Qt.rect(-fillet, -fillet, winW + 2 * fillet, fillet), material))
                    }
                    return shapes
                })(),
            dent: root.frameActive && root._dentPopout ? root._dentPopout.dent : null,
            deforms: ({})
        })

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
        opacity: root._popout ? root._popout.floatOpacity : 0

        transform: Translate {
            x: root._popout ? root._popout.floatOffsetX : 0
            y: root._popout ? root._popout.floatOffsetY : 0
        }
    }
}
