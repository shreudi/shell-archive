pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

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
    readonly property bool isFloatFree: bar && bar.geometry.isFloatFree
    readonly property bool isFloatIsolated: bar && bar.geometry.isFloatIsolated
    readonly property bool isWaterdrop: bar && bar.geometry.isWaterdrop
    readonly property bool isHugging: bar && bar.geometry.isHugging
    readonly property bool isConnectedIsolated: bar && bar.geometry.isConnectedIsolated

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

    // Connected isolated mode: three islands flush to the frame ring.
    BarConnectedIsolated {
        id: connectedIsolatedBarBg

        visible: root.hasBar && root.isConnectedIsolated
        bar: root.bar
        frameThickness: root.frameThickness
    }

    // Hugging mode: bar hugs the frame ring.
    BarHugging {
        id: huggingBarBg

        visible: root.hasBar && root.isHugging && !root.frameRingVisible
        bar: root.bar
    }
}
