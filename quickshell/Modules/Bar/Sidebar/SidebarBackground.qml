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

    readonly property var activeOverlay: MatusOverlays.activeOverlay
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar && activeOverlay.isSidebar === true
    readonly property var _overlay: (root.hasOverlay && root.activeOverlay) ? root.activeOverlay : null
    readonly property bool isBarRight: (root.bar && root.bar.geometry) ? root.bar.geometry.isRight : (MatusConfig.bar.position === "right")
    readonly property bool isLeft: hasOverlay ? (activeOverlay.isLeft === true) : isBarRight
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    readonly property string effectiveMode: hasOverlay ? activeOverlay.effectiveMode : "float"
    readonly property bool isFloat: effectiveMode === "float"
    readonly property bool isWaterdrop: effectiveMode === "waterdrop"
    readonly property bool isHugging: effectiveMode === "hugging"
    // Connected hugging uses the frame band as its background; only its content
    // follows the side-pinned jelly matrix.
    readonly property bool frameFillActive: root.barConnected && root.isHugging && root._overlay
    readonly property bool frameFillLeft: root.isLeft
    readonly property real frameFillProgress: (root.frameFillActive && root._overlay) ? root._overlay.visualRevealProgress : 0
    readonly property real frameFillWidth: (root.frameFillActive && root._overlay) ? root._overlay.sidebarWidth * root.frameFillProgress : 0
    // Blob-field feeder (waterdrop sidebar): the body rect with the old corner
    // table — the union with the frame ring replaces the concave flare fillets.
    // Connected hugging feeds nothing (the swollen band is the silhouette); a
    // plain strip feeds only when the frame ring is dropped (fullscreen).
    readonly property var fieldFeed: ({
            shapes: (() => {
                    const p = root.hasOverlay ? root.activeOverlay : null
                    if (!p || root.isFloat)
                        return []
                    const filletSize = p.filletSize
                    const material = root.barConnected ? 0 : 1
                    const shapes = []
                    if (root.isHugging) {
                        if (!root.frameActive) {
                            const rect = Qt.rect(root.isLeft ? 0 : root.targetScreen.width - p.sidebarWidth * p.visualRevealProgress, root.y, p.sidebarWidth * p.visualRevealProgress, root.height)
                            const body = BlobJelly.rectFor(rect, false, p.deformStretch, root.isLeft)
                            shapes.push(BlobFieldShapes.bodyShape("sidebar", body, BlobFieldShapes.zeroCorners(), {
                                joins: "frame",
                                fuse: filletSize,
                                material: material
                            }))
                        }
                    } else if (root.isWaterdrop) {
                        const rect = Qt.rect(root.x, root.y + filletSize, root.width, Math.max(0, root.height - 2 * filletSize))
                        const body = BlobJelly.rectFor(rect, false, p.deformStretch, root.isLeft)
                        const fuse = MatusConfig.bar.roundCornerSize * 2
                        const fuseScale = BlobJelly.fuseScale(root.width, fuse)
                        shapes.push(BlobFieldShapes.bodyShape("sidebar", body, {
                            tl: root.isLeft ? 0 : Theming.radiusLg,
                            tr: root.isLeft ? Theming.radiusLg : 0,
                            br: root.isLeft ? Theming.radiusLg : 0,
                            bl: root.isLeft ? 0 : Theming.radiusLg
                        }, {
                            joins: root.barConnected ? "frame" : "sidebarEdge",
                            fuse: fuse * fuseScale,
                            material: material
                        }))
                    } else {
                        return []
                    }
                    if (!root.barConnected)
                        shapes.push(BlobFieldShapes.edgeShape("sidebarEdge", Qt.rect(root.isLeft ? root.x - filletSize : root.x + root.width, root.y - filletSize, filletSize, root.height + 2 * filletSize), material))
                    return shapes
                })(),
            dent: (() => {
                    const p = root._overlay
                    return root.frameActive && p ? p.dent : null
                })(),
            deforms: ({})
        })

    visible: hasOverlay && activeOverlay.revealProgress > 0
    x: hasOverlay ? activeOverlay.bgX : 0
    y: hasOverlay ? activeOverlay.bgY : 0
    width: hasOverlay ? activeOverlay.bgWidth : 0
    height: hasOverlay ? activeOverlay.bgHeight : 0

    // Float mode: detached rounded capsule with independent surface background
    Rectangle {
        visible: root.hasOverlay && root.isFloat
        anchors.fill: parent
        radius: Theming.radiusLg
        color: Theming.surface
    }
}
