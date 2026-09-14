pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    implicitWidth: 240
    implicitHeight: 240
    width: implicitWidth
    height: implicitHeight

    opacity: 0.0
    scale: 0.9

    Component.onCompleted: {
        Qt.callLater(popAnim.start);
    }

    PopAnim {
        id: popAnim

        target: root
    }

    // Main widget background changed to an organic Material shape
    MaterialShape {
        anchors.fill: parent
        shape: MaterialShape.Shape.Pill
        color: Theming.surfaceContainer
    }

    // Temperature Text
    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 36
        anchors.topMargin: 42
        text: MatusWeatherService.temperature.replace("°C", "°").replace("°F", "°")
        color: Theming.primary
        renderType: Text.NativeRendering
        font.family: Theming.fontFamily
        font.pixelSize: 76
        font.variableAxes: ({
                "wght": 500,
                "wdth": 100
            })
        z: 1
    }

    // Icon slot
    Item {
        id: iconSlot

        width: 112
        height: 112

        anchors {
            left: parent.left
            bottom: parent.bottom
            margins: 24
        }

        MaterialShape {
            anchors.fill: parent
            shape: MaterialShape.Shape.Circle
            color: Theming.primary

            MatusIcon {
                anchors.centerIn: parent
                text: MatusWeatherService.iconName
                fill: 1
                color: Theming.primaryContainer
                font.pixelSize: 100
            }
        }
    }
}
