pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Background silhouette for the right-edge Sidebar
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
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    readonly property string effectiveMode: hasOverlay ? activeOverlay.effectiveMode : "float"
    readonly property bool isFloat: effectiveMode === "float"
    readonly property bool isWaterdrop: effectiveMode === "waterdrop"
    readonly property bool isHugging: effectiveMode === "hugging"

    // Chrome fade follows the bar: bezel-opaque only when connected
    readonly property real chromeOpacity: (root.hasOverlay && !root.isFloat && root.barConnected) ? 1 : Theming.floatSurfaceOpacity
    readonly property color chromeColor: root.barConnected ? Theming.connectedSurface : Theming.surface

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

    // Hugging mode: flush to the right edge with concave flare fillets on TopRight and BottomRight
    Item {
        id: huggingBg

        readonly property real filletSize: root.hasOverlay ? root.activeOverlay.filletSize : Theming.bulgeSize

        visible: root.hasOverlay && root.isHugging
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: root.chromeColor
            connectTop: true
            connectBottom: true
            connectRight: true
            connectLeft: false
            bodyX: huggingBg.filletSize
            bodyY: 0
            bodyWidth: Math.max(0, parent.width - huggingBg.filletSize)
            bodyHeight: parent.height
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            fillets: [
                {
                    "x": 0,
                    "y": 0,
                    "size": huggingBg.filletSize,
                    "corner": MatusConcavedRect.CornerEnum.TopRight
                },
                {
                    "x": 0,
                    "y": Math.max(0, parent.height - huggingBg.filletSize),
                    "size": huggingBg.filletSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomRight
                }
            ]
        }
    }

    // Waterdrop mode: organic capsule emerging from the right bezel with concave fillets
    Item {
        id: waterdropBg

        readonly property real filletSize: root.hasOverlay ? root.activeOverlay.filletSize : Theming.bulgeSize

        visible: root.hasOverlay && root.isWaterdrop
        anchors.fill: parent

        MatusConcavedRect {
            anchors.fill: parent
            color: root.chromeColor
            connectTop: false
            connectBottom: false
            connectRight: true
            connectLeft: false
            bodyX: 0
            bodyY: waterdropBg.filletSize
            bodyWidth: parent.width
            bodyHeight: Math.max(0, parent.height - 2 * waterdropBg.filletSize)
            topLeftRadius: Theming.radiusLg
            bottomLeftRadius: Theming.radiusLg
            topRightRadius: 0
            bottomRightRadius: 0
            fillets: [
                {
                    "x": Math.max(0, parent.width - waterdropBg.filletSize - root.effectiveFrameThickness),
                    "y": 0,
                    "size": waterdropBg.filletSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": Math.max(0, parent.width - waterdropBg.filletSize - root.effectiveFrameThickness),
                    "y": Math.max(0, parent.height - waterdropBg.filletSize),
                    "size": waterdropBg.filletSize,
                    "corner": MatusConcavedRect.CornerEnum.TopRight
                }
            ]
        }
    }
}
