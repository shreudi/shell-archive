pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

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

        MatusShellShadow {}
    }
}
