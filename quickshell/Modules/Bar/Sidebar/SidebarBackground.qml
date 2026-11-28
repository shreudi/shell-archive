pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Background silhouette for the Sidebar (right-edge by default, left-edge when bar is on the right)
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var targetScreen: null
    property real frameThickness: 0

    readonly property bool hasBar: {
        if (!bar)
            return false
        if (!bar.screen)
            return true
        return bar.screen === targetScreen
    }

    // --- Active Overlay State ---
    readonly property var activeOverlay: MatusOverlays.activeOverlay
    readonly property bool hasOverlay: activeOverlay !== null && root.hasBar && activeOverlay.isSidebar === true
    readonly property bool isBarRight: (root.bar && root.bar.geometry) ? root.bar.geometry.isRight : (MatusConfig.bar.position === "right")
    readonly property bool isLeft: hasOverlay ? (activeOverlay.isLeft === true) : isBarRight
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    readonly property string effectiveMode: hasOverlay ? activeOverlay.effectiveMode : "float"
    readonly property bool isFloat: effectiveMode === "float"
    readonly property bool isWaterdrop: effectiveMode === "waterdrop"
    readonly property bool isHugging: effectiveMode === "hugging"

    // Chrome fade follows the bar: bezel-opaque only when connected
    readonly property real chromeOpacity: (root.hasOverlay && !root.isFloat && root.barConnected) ? 1 : Theming.floatSurfaceOpacity

    // Blob-field feeder (hugging/waterdrop sidebar): the body rect with the old
    // corner table — the union with the frame ring replaces the concave flare
    // fillets. Without a frame (float bar) a synthetic strip just off the screen
    // edge keeps the flare look. Float sidebar stays on the Rectangle;
    // connected-styled sidebar on a float bar rides the field's float material
    // (surface + fade).
    readonly property var fieldShapes: {
        const p = root.hasOverlay ? root.activeOverlay : null
        if (!p || root.isFloat)
            return []
        const filletSize = p.filletSize
        const material = root.barConnected ? 0 : 1
        const shapes = []
        if (root.isHugging)
            shapes.push({
                id: "sidebar",
                x: root.x + (root.isLeft ? 0 : filletSize),
                y: root.y,
                width: Math.max(0, root.width - filletSize),
                height: root.height,
                corners: {
                    tl: 0,
                    tr: 0,
                    br: 0,
                    bl: 0
                },
                joins: root.barConnected ? "frame" : "sidebarEdge",
                fuse: filletSize,
                material: material
            })
        else if (root.isWaterdrop)
            shapes.push({
                id: "sidebar",
                x: root.x,
                y: root.y + filletSize,
                width: root.width,
                height: Math.max(0, root.height - 2 * filletSize),
                corners: {
                    tl: root.isLeft ? 0 : Theming.radiusLg,
                    tr: root.isLeft ? Theming.radiusLg : 0,
                    br: root.isLeft ? Theming.radiusLg : 0,
                    bl: root.isLeft ? 0 : Theming.radiusLg
                },
                joins: root.barConnected ? "frame" : "sidebarEdge",
                fuse: filletSize,
                material: material
            })
        else
            return []
        if (!root.barConnected)
            shapes.push({
                id: "sidebarEdge",
                x: root.isLeft ? root.x - filletSize : root.x + root.width,
                y: root.y - filletSize,
                width: filletSize,
                height: root.height + 2 * filletSize,
                corners: {
                    tl: 0,
                    tr: 0,
                    br: 0,
                    bl: 0
                },
                material: material
            })
        return shapes
    }

    clip: true
    visible: hasOverlay && activeOverlay.revealProgress > 0
    opacity: root.chromeOpacity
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
