// MaterialWatermark — the M3 "nothing" empty-state watermark: an Arrow /
// SoftBurst / mirrored-Slanted shape cluster used as a decorative placeholder
// above empty-state text. GPU-rendered like MaterialShape — static by design.

import QtQuick
import qs.Core
import qs.Components.Shapes

Item {
    id: root

    // --- Public API ---
    // Cluster tint — keep low-contrast against the host surface.
    property color color: Theming.withAlpha(Theming.surfaceVariantOn, 0.08)

    // --- Layout & Geometry ---
    implicitWidth: 120 * Theming.paddingMultiplier
    implicitHeight: 96 * Theming.paddingMultiplier

    // Top shape — Arrow
    MaterialShape {
        shape: MaterialShape.Shape.Arrow
        implicitSize: 48 * Theming.paddingMultiplier
        color: root.color
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
    }

    // Bottom-left shape — SoftBurst, pushed slightly left of center
    MaterialShape {
        shape: MaterialShape.Shape.SoftBurst
        implicitSize: 48 * Theming.paddingMultiplier
        color: root.color
        anchors.right: parent.horizontalCenter
        anchors.rightMargin: 4 * Theming.paddingMultiplier
        anchors.bottom: parent.bottom
    }

    // Bottom-right shape — mirrored, slightly rotated Slanted
    MaterialShape {
        id: slanted

        shape: MaterialShape.Shape.Slanted
        implicitSize: 44 * Theming.paddingMultiplier
        color: root.color
        anchors.left: parent.horizontalCenter
        anchors.leftMargin: 4 * Theming.paddingMultiplier
        anchors.bottom: parent.bottom
        layer.enabled: visible && root.visible
        layer.smooth: true
        rotation: -5
        transform: Scale {
            xScale: -1
            origin.x: slanted.width / 2
            origin.y: slanted.height / 2
        }
    }
}
