pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Status bar background renderer: handles float (free & isolated), waterdrop,
// connected-isolated (M3-hug), and hugging modes.
// Positioned via the bar content property mappings.
Item {
    id: root

    property var bar: null
    property var targetScreen: null
    property bool frameRingVisible: false

    readonly property bool hasBar: {
        if (!bar)
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property bool isFloatFree: bar && bar.geometry.isFloatFree
    readonly property bool isFloatIsolated: bar && bar.geometry.isFloatIsolated
    readonly property bool isHugging: bar && bar.geometry.isHugging
    // Blob-field descriptors for the connected silhouettes (consumed by ShellBackgrounds)
    readonly property var fieldShapes: barFieldShapes.shapes

    anchors.fill: parent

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

    // Hugging mode: bar hugs the frame ring.
    BarHugging {
        id: huggingBarBg

        visible: root.hasBar && root.isHugging && !root.frameRingVisible
        bar: root.bar
    }

    // Blob-field feeder: waterdrop + connected-isolated silhouettes
    BarFieldShapes {
        id: barFieldShapes

        bar: root.bar
        hasBar: root.hasBar
        frameActive: root.frameRingVisible
    }
}
