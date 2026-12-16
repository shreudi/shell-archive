pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core

// Hugging background: full-height strip fused into the frame ring.
// Faded once by the shellBackground layer — no per-container fade.
Item {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Along-Across Geometry ---
    // Reuses BarGeometry.barRect so background and content share one rect.
    readonly property var hugRect: bar && bar.geometry ? bar.geometry.barRect : Qt.rect(0, 0, 0, 0)
    readonly property var offsetDelta: bar && bar.state ? bar.state.offsetDelta : Qt.rect(0, 0, 0, 0)

    x: root.hugRect.x
    y: root.hugRect.y
    width: root.hugRect.width
    height: root.hugRect.height

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }

    // Fused frame strip; the shellBackground layer owns the single fade.
    Rectangle {
        anchors.fill: parent
        color: Theming.surface
        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }
    }
}
