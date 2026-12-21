pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import "../../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core
import qs.Modules.Bar

Item {
    id: root

    property bool hasBar: false
    property bool frameActive: false

    readonly property var _overlays: root.hasBar ? MatusOverlays.visibleOverlaysWhere(o => o.isPopout === true && o.isEdgeAnchored === true) : []
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    readonly property real revealProgress: {
        let maxP = 0
        for (let i = 0; i < _overlays.length; i++) {
            const p = _overlays[i]
            if (p && p.contentSpatialProgress > maxP)
                maxP = p.contentSpatialProgress
        }
        return Math.max(0, Math.min(1, maxP))
    }

    // Fuses top-edge body with frame ring or synthetic off-screen edge strip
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
                        const across = p.acrossExtentFor(p.contentHeight)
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
                        const body = BlobJelly.rectFor(Qt.rect(bodyX, bodyY, bodyWidth, bodyAcross), true, p.stretch, true, p.compressJelly)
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
            dents: root.frameActive ? MatusOverlays.collectOverlayDents(root._overlays) : [],
            deforms: ({})
        })

    visible: root._overlays.length > 0
    anchors.fill: parent

    // Floating-mode cards
    BarPopoutFloatCards {
        model: root._overlays
    }
}
