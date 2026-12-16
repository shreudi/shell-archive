pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Floating-mode card backgrounds shared by BarPopoutBackground and BarPopoutTopBackground.
Repeater {
    id: root

    delegate: Rectangle {
        required property var modelData

        visible: modelData !== null && !modelData.isConnected
        x: modelData.bgX
        y: modelData.bgY
        width: modelData.bgWidth
        height: modelData.bgHeight
        radius: Theming.radiusLg
        color: Theming.surface
        opacity: modelData.contentSpatialProgress

        transform: Translate {
            x: modelData.floatOffsetX
            y: modelData.floatOffsetY
        }
    }
}
