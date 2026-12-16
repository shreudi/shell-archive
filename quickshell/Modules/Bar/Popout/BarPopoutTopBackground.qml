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

    readonly property var _overlays: {
        if (!root.hasBar)
            return []
        const all = MatusOverlays.visibleOverlays
        const out = []
        for (let i = 0; i < all.length; i++) {
            const o = all[i]
            if (o && o.isPopout === true && o.isEdgeAnchored === true)
                out.push(o)
        }
        return out
    }
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"

    // Blob-field feeder: body hangs from the top edge (bezel-side corners 0,
    // free corners radiusLg) and fuses with the frame, or with the edge strip
    // when the ring is absent. Fuse depth is the popout's bulge size.
    readonly property var fieldFeed: ({
            shapes: (() => {
                    const list = root._overlays
                    if (list.length === 0)
                        return []
                    const shapes = []
                    let addedEdge = false
                    for (let i = 0; i < list.length; i++) {
                        const p = list[i]
                        if (!p || !p.isConnected)
                            continue
                        const across = BlobJelly.jellyExtent(p.contentHeight, p.roundedCornerRadius, p.contentSpatialProgress)
                        if (across <= 0)
                            continue
                        const fillet = p.roundedCornerRadius
                        const material = root.barConnected ? 0 : 1
                        // Body footprint is the popup itself; connectionPadding only gives the flares room.
                        const bodyX = p.bgX + (p.doubleRoundedCorners ? fillet : 0)
                        const bodyY = root.frameActive ? p.bgY : 0
                        const bodyWidth = p.popupWidth
                        const bodyAcross = across + (root.frameActive ? 0 : p.bgY)
                        const fuseScale = BlobJelly.fuseScale(Math.min(bodyWidth, bodyAcross), fillet)
                        // Full width through the whole close (user-approved): no perpendicular
                        // area-preserve squash — only the across axis collapses toward the edge.
                        const body = BlobJelly.rectFor(Qt.rect(bodyX, bodyY, bodyWidth, bodyAcross), true, p.stretch, true, false)
                        shapes.push(BlobFieldShapes.bodyShape("popoutTop-" + i, body, BlobFieldShapes.edgeCorners(BlobFieldShapes.Horizontal, true, Theming.radiusLg), {
                            joins: root.frameActive ? "frame" : "popoutTopEdge",
                            fuse: fillet * fuseScale,
                            material: material
                        }))
                        if (!root.frameActive && !addedEdge) {
                            addedEdge = true
                            const winW = p.bar && p.bar.geometry ? p.bar.geometry.windowWidth : 0
                            shapes.push(BlobFieldShapes.edgeShape("popoutTopEdge", Qt.rect(-fillet, -fillet, winW + 2 * fillet, fillet), material))
                        }
                    }
                    return shapes
                })(),
            dents: (() => {
                    if (!root.frameActive)
                        return []
                    const out = []
                    const list = root._overlays
                    for (let i = 0; i < list.length; i++) {
                        const d = list[i].dent
                        if (d)
                            out.push(d)
                    }
                    return out
                })(),
            deforms: ({})
        })

    visible: root._overlays.length > 0
    anchors.fill: parent

    // Floating-mode cards
    Repeater {
        model: root._overlays

        Rectangle {
            required property var modelData

            visible: modelData !== null && !modelData.isConnected
            x: modelData.bgX
            y: modelData.bgY
            width: modelData.bgWidth
            height: modelData.bgHeight
            radius: Theming.radiusLg
            color: Theming.surface
            opacity: modelData.floatOpacity

            transform: Translate {
                x: modelData.floatOffsetX
                y: modelData.floatOffsetY
            }
        }
    }
}
