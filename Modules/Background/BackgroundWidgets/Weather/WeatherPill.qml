pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.weather.pill

    // Colors (matugen roles picked by config; on-colors follow the M3 pairing)
    readonly property color bgColor: Theming.roleColor(root.cfg.backgroundColor)
    readonly property color accentColor: Theming.roleColor(root.cfg.accentColor)
    readonly property color accentColorOn: Theming.roleOnColor(root.cfg.accentColor)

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
        color: root.bgColor
    }

    // Temperature Text
    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 36
        anchors.topMargin: 42
        text: MatusWeatherService.temperature.replace("°C", "°").replace("°F", "°")
        color: root.accentColor
        renderType: Text.NativeRendering
        font.family: Theming.fontFamily
        font.pixelSize: 76
        font.variableAxes: ({
                "wght": 700,
                "wdth": 100
            })
        z: 1
    }

    // Icon slot
    Item {
        id: iconSlot

        width: 110
        height: 110

        anchors {
            left: parent.left
            bottom: parent.bottom
            margins: 24
        }

        MaterialShape {
            anchors.fill: parent
            shape: MaterialShape.Shape.Cookie9Sided
            color: root.accentColor

            MatusIcon {
                anchors.centerIn: parent
                text: MatusWeatherService.iconName
                fill: 1
                color: root.accentColorOn
                font.pixelSize: 50
            }
        }
    }
}
