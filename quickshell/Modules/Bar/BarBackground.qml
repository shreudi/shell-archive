pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Status bar background renderer: handles float (free & isolated), waterdrop,
// connected-isolated (M3-hug), and hugging modes.
// Positioned via the bar content property mappings.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var targetScreen: null
    property bool frameRingVisible: false
    property real frameThickness: 0

    // --- Bar Geometry Mappings ---
    readonly property bool hasBar: {
        if (!bar)
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool isVertical: bar ? bar.isVertical : false
    readonly property bool isLeftBar: bar ? bar.isLeftBar : false
    readonly property bool isRightBar: bar ? bar.isRightBar : false
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barLength: bar ? bar.barLength : 0
    readonly property real barContentWidth: bar ? bar.contentWidth : 0
    readonly property real barTopPad: bar ? (isBottom ? bar.bottomPad : bar.topPad) : 0
    readonly property real barSidePad: bar ? (isLeftBar ? bar.leftPad : bar.rightPad) : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property real barTranslateX: bar ? bar.revealTranslateX : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0
    readonly property bool isFloat: bar && bar.isFloat
    readonly property bool isFloatFree: bar && bar.isFloatFree
    readonly property bool isFloatIsolated: bar && bar.isFloatIsolated
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging
    readonly property bool isConnectedIsolated: bar && bar.isConnectedIsolated
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property color barColor: Theming.surface

    anchors.fill: parent

    // === Bar Backgrounds ===
    // Float free mode: centered floating capsule.
    BarFloatPill {
        id: floatBarBg

        visible: root.hasBar && root.isFloatFree
        opacity: Theming.floatSurfaceOpacity
        bar: root.bar
    }

    // Isolated float mode: independent floating islands for left, middle, right sections.
    BarFloatIsolated {
        id: isolatedBarBg

        visible: root.hasBar && root.isFloatIsolated
        opacity: Theming.floatSurfaceOpacity
        bar: root.bar
    }

    // Waterdrop mode: centered pill merging into the frame ring.
    BarWaterdrop {
        id: waterdropBarBgContainer

        visible: root.hasBar && root.isWaterdrop
        bar: root.bar
        frameThickness: root.frameThickness
    }

    // 3. Connected Isolated
    BarConnectedIsolated {
        id: connectedIsolatedBarBg

        visible: root.hasBar && root.isConnectedIsolated
        bar: root.bar
        frameThickness: root.frameThickness
    }

    // 4. Hugging
    Item {
        id: huggingBarBg

        // Faded once by the shellBackground layer overlaps the frame ring
        visible: root.hasBar && root.isHugging && !root.frameRingVisible
        x: root.isVertical ? (root.isLeftBar ? root.barInset : (parent.width - width - root.barInset)) : root.barInset
        y: root.isVertical ? root.barInset : (!root.isBottom ? root.barInset : (parent.height - height - root.barInset))
        width: root.isVertical ? root.barContentHeight : (parent.width - 2 * root.barInset)
        height: root.isVertical ? (parent.height - 2 * root.barInset) : root.barContentHeight

        transform: Translate {
            x: root.isVertical ? (root.barTranslateX + root.barOffsetX) : root.barOffsetX
            y: root.isVertical ? root.barOffsetY : root.barTranslateY
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.connectedSurface
        }
    }
}
