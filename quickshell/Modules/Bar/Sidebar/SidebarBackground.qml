pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import "../../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core

// Background silhouette for the Sidebar (right-edge by default, left-edge when bar is on the right)
Item {
    id: root

    property var bar: null
    property var targetScreen: null
    property bool frameActive: false

    readonly property bool hasBar: {
        if (!bar)
            return false
        if (!bar.screen)
            return true
        return bar.screen === targetScreen
    }

    readonly property var _overlays: {
        if (!root.hasBar)
            return []
        const all = MatusOverlays.visibleOverlays
        const out = []
        for (let i = 0; i < all.length; i++) {
            const o = all[i]
            if (o && o.isSidebar === true)
                out.push(o)
        }
        return out
    }
    readonly property var _focusSidebar: {
        const active = MatusOverlays.activeOverlay
        if (root.hasBar && active && active.isSidebar === true)
            return active
        return root._overlays.length > 0 ? root._overlays[root._overlays.length - 1] : null
    }
    readonly property bool isBarRight: (root.bar && root.bar.geometry) ? root.bar.geometry.isRight : (MatusConfig.bar.position === "right")
    readonly property bool isLeft: _focusSidebar ? (_focusSidebar.isLeft === true) : isBarRight
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    readonly property string effectiveMode: _focusSidebar ? _focusSidebar.effectiveMode : "float"
    readonly property bool isHugging: effectiveMode === "hugging"
    // Connected hugging uses the frame band as its background; only its content
    // follows the side-pinned jelly matrix.
    readonly property bool frameFillActive: root.barConnected && root.isHugging && root._focusSidebar !== null
    readonly property bool frameFillLeft: root.isLeft
    readonly property real frameFillProgress: (root.frameFillActive && root._focusSidebar) ? root._focusSidebar.visualRevealProgress : 0
    readonly property real frameFillWidth: (root.frameFillActive && root._focusSidebar) ? root._focusSidebar.sidebarWidth * root.frameFillProgress : 0
    // Blob-field feeder (waterdrop sidebar): the body rect with the old corner
    // table — the union with the frame ring replaces the concave flare fillets.
    // Connected hugging feeds nothing (the swollen band is the silhouette); a
    // plain strip feeds only when the frame ring is dropped (fullscreen).
    readonly property var fieldFeed: ({
            shapes: (() => {
                    const list = root._overlays
                    if (list.length === 0)
                        return []
                    const shapes = []
                    const material = root.barConnected ? 0 : 1
                    for (let i = 0; i < list.length; i++) {
                        const p = list[i]
                        if (!p || p.effectiveMode === "float" || p.revealProgress <= 0)
                            continue
                        const left = p.isLeft === true
                        const filletSize = p.filletSize
                        const edgeId = "sidebarEdge-" + i
                        if (p.effectiveMode === "hugging") {
                            if (!root.frameActive) {
                                const rect = Qt.rect(left ? 0 : root.targetScreen.width - p.sidebarWidth * p.visualRevealProgress, p.bgY, p.sidebarWidth * p.visualRevealProgress, p.bgHeight)
                                const body = BlobJelly.rectFor(rect, false, p.deformStretch, left)
                                shapes.push(BlobFieldShapes.bodyShape("sidebar-" + i, body, BlobFieldShapes.zeroCorners(), {
                                    joins: "frame",
                                    fuse: filletSize,
                                    material: material
                                }))
                            }
                        } else if (p.effectiveMode === "waterdrop") {
                            const rect = Qt.rect(p.bgX, p.bgY + filletSize, p.bgWidth, Math.max(0, p.bgHeight - 2 * filletSize))
                            const body = BlobJelly.rectFor(rect, false, p.deformStretch, left)
                            const fuse = MatusConfig.bar.roundCornerSize * 2
                            const fuseScale = BlobJelly.fuseScale(p.bgWidth, fuse)
                            shapes.push(BlobFieldShapes.bodyShape("sidebar-" + i, body, {
                                tl: left ? 0 : Theming.radiusLg,
                                tr: left ? Theming.radiusLg : 0,
                                br: left ? Theming.radiusLg : 0,
                                bl: left ? 0 : Theming.radiusLg
                            }, {
                                joins: root.barConnected ? "frame" : edgeId,
                                fuse: fuse * fuseScale,
                                material: material
                            }))
                        } else {
                            continue
                        }
                        if (!root.barConnected)
                            shapes.push(BlobFieldShapes.edgeShape(edgeId, Qt.rect(left ? p.bgX - filletSize : p.bgX + p.bgWidth, p.bgY - filletSize, filletSize, p.bgHeight + 2 * filletSize), material))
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

    // Float mode: detached rounded capsules with independent surface background
    Repeater {
        model: root._overlays

        Rectangle {
            required property var modelData

            visible: modelData !== null && modelData.effectiveMode === "float" && modelData.revealProgress > 0
            x: modelData.bgX
            y: modelData.bgY
            width: modelData.bgWidth
            height: modelData.bgHeight
            radius: Theming.radiusLg
            color: Theming.surface
        }
    }
}
