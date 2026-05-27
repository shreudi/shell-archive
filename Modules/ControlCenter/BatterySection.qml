import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import qs.Core

Column {
    id: root

    width: parent.width
    spacing: Theming.spacingSm
    visible: MatusServices.MatusBatteryService.isPresent

    RowLayout {
        width: parent.width
        spacing: Theming.spacing

        Text {
            text: MatusServices.MatusBatteryService.isCharging ? "battery_charging_full" : (MatusServices.MatusBatteryService.isFull ? "battery_full" : "battery_5_bar")
            color: MatusServices.MatusBatteryService.status === "Discharging" && MatusServices.MatusBatteryService.percentage < 20 ? Theming.error : (MatusServices.MatusBatteryService.isFull ? Theming.tertiary : Theming.primary)
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeXl
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            spacing: 0
            Layout.alignment: Qt.AlignVCenter

            Text {
                text: MatusServices.MatusBatteryService.percentage + "%"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeXxl
                font.bold: true
            }

            Text {
                text: MatusServices.MatusBatteryService.status
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
            }
        }
    }

    Text {
        text: "Time remaining: " + MatusServices.MatusBatteryService.timeRemaining
        color: Theming.surfaceVariantOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSm
    }

    Text {
        visible: MatusServices.MatusBatteryService.cycleCount >= 0
        text: "Cycle count: " + MatusServices.MatusBatteryService.cycleCount
        color: Theming.surfaceVariantOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSm
    }
}
