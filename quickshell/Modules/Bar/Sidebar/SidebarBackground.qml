pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Background silhouette for the Sidebar (right-edge by default, left-edge when bar is on the right)
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var targetScreen: null
    property real frameThickness: 0

    readonly property real effectiveFrameThickness: root.frameThickness > 0 ? root.frameThickness : ((root.bar && root.bar.geometry && root.bar.geometry.frameInset > 0) ? root.bar.geometry.frameInset : MatusConfig.bar.connectedFrameThickness)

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
    readonly property color chromeColor: root.barConnected ? Theming.connectedSurface : Theming.surface

    // Blob-field feeder (hugging/waterdrop sidebar behind blobChrome): the body
    // rect with the old corner table — the union with the frame ring replaces
    // the concave flare fillets. Float sidebar stays on the Rectangle.
    readonly property var fieldShapes: {
        const p = root.hasOverlay ? root.activeOverlay : null
        if (!MatusConfig.appearance.blobChrome || !p || root.isFloat || !root.barConnected)
            return []
        const filletSize = p.filletSize
        if (root.isHugging)
            return [
                {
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
                    joins: "frame",
                    fuse: filletSize
                }
            ]
        if (root.isWaterdrop)
            return [
                {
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
                    joins: "frame",
                    fuse: filletSize
                }
            ]
        return []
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

    // Hugging mode: flush to screen edge with concave flare fillets
    // (kept as the !blobChrome rollback path)
    Item {
        id: huggingBg

        readonly property real filletSize: root.hasOverlay ? root.activeOverlay.filletSize : Theming.bulgeSize

        visible: root.hasOverlay && root.isHugging && !(MatusConfig.appearance.blobChrome && root.barConnected)
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: root.chromeColor
            connectTop: true
            connectBottom: true
            connectRight: !root.isLeft
            connectLeft: root.isLeft
            bodyX: root.isLeft ? 0 : huggingBg.filletSize
            bodyY: 0
            bodyWidth: Math.max(0, parent.width - huggingBg.filletSize)
            bodyHeight: parent.height
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            fillets: [
                {
                    "x": root.isLeft ? Math.max(0, parent.width - huggingBg.filletSize) : 0,
                    "y": 0,
                    "size": huggingBg.filletSize,
                    "corner": root.isLeft ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                },
                {
                    "x": root.isLeft ? Math.max(0, parent.width - huggingBg.filletSize) : 0,
                    "y": Math.max(0, parent.height - huggingBg.filletSize),
                    "size": huggingBg.filletSize,
                    "corner": root.isLeft ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                }
            ]
        }
    }

    // Waterdrop mode: organic capsule emerging from the bezel with concave fillets
    // (kept as the !blobChrome rollback path)
    Item {
        id: waterdropBg

        readonly property real filletSize: root.hasOverlay ? root.activeOverlay.filletSize : Theming.bulgeSize

        visible: root.hasOverlay && root.isWaterdrop && !(MatusConfig.appearance.blobChrome && root.barConnected)
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: root.chromeColor
            connectTop: false
            connectBottom: false
            connectRight: !root.isLeft
            connectLeft: root.isLeft
            bodyX: 0
            bodyY: waterdropBg.filletSize
            bodyWidth: parent.width
            bodyHeight: Math.max(0, parent.height - 2 * waterdropBg.filletSize)
            topLeftRadius: root.isLeft ? 0 : Theming.radiusLg
            bottomLeftRadius: root.isLeft ? 0 : Theming.radiusLg
            topRightRadius: root.isLeft ? Theming.radiusLg : 0
            bottomRightRadius: root.isLeft ? Theming.radiusLg : 0
            fillets: [
                {
                    "x": root.isLeft ? root.effectiveFrameThickness : Math.max(0, parent.width - waterdropBg.filletSize - root.effectiveFrameThickness),
                    "y": 0,
                    "size": waterdropBg.filletSize,
                    "corner": root.isLeft ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": root.isLeft ? root.effectiveFrameThickness : Math.max(0, parent.width - waterdropBg.filletSize - root.effectiveFrameThickness),
                    "y": Math.max(0, parent.height - waterdropBg.filletSize),
                    "size": waterdropBg.filletSize,
                    "corner": root.isLeft ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                }
            ]
        }
    }
}
