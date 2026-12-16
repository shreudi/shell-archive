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

        transform: Translate {
            x: modelData.floatOffsetX
            y: modelData.floatOffsetY
        }

        RectangularShadow {
            anchors.fill: parent
            z: -1
            visible: MatusConfig.appearance.shadowsEnabled
            radius: parent.radius
            blur: Theming.shellShadowBlurMax
            color: Theming.withAlpha(Theming.shellShadowColor, Theming.shellShadowOpacity)
        }
    }
}
