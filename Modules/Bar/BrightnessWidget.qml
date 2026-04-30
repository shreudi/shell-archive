import QtQuick
import qs.Common
import qs.Widgets
import qs.Services

Item {
    id: root

    property string section: ""
    property var parentScreen: null

    readonly property string brightnessIcon: {
        const b = BrightnessService.brightness
        if (b <= 0) return "brightness_low"
        if (b <= 33) return "brightness_low"
        if (b <= 66) return "brightness_medium"
        if (b <= 99) return "brightness_high"
        return "brightness_high"
    }

    implicitWidth: iconItem.width + Theme.spacingM
    implicitHeight: Theme.widgetHeight

    MatusIcon {
        id: iconItem
        iconName: root.brightnessIcon
        iconSize: 18
        color: Theme.textSecondary
        anchors.centerIn: parent
    }

    MatusStateLayer {
        anchors.fill: parent
        stateColor: Theme.textPrimary
        cornerRadius: Theme.cornerRadiusSmall
        tooltipText: "Brightness: " + BrightnessService.brightness + "%"
        tooltipSide: "bottom"

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => {
                const delta = Math.sign(wheel.angleDelta.y) * 5
                if (delta > 0)
                    BrightnessService.incrementBrightness(delta)
                else
                    BrightnessService.decrementBrightness(Math.abs(delta))
            }
        }
    }
}
