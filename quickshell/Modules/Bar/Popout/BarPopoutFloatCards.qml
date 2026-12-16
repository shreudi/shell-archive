pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core

// Floating-mode card backgrounds shared by BarPopoutBackground and BarPopoutTopBackground.
Repeater {
    id: root

    delegate: Rectangle {
        required property var modelData

        visible: modelData !== null && !modelData.isConnected && (modelData.isOpen || modelData.contentSpatialProgress > 0)
        x: modelData.bgX
        y: modelData.bgY
        width: modelData.bgWidth
        height: modelData.bgHeight
        radius: Theming.radiusLg
        color: Theming.surface
        layer.enabled: visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        transform: Translate {
            x: modelData.floatOffsetX
            y: modelData.floatOffsetY
        }
    }
}
