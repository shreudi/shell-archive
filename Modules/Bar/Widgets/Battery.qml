import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core
import qs.Services

MatusBarWidget {
    id: root

    visible: MatusBatteryService.isPresent
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    readonly property bool lowBattery: MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20
    readonly property string iconName: {
        var pct = MatusBatteryService.percentage;
        if (MatusBatteryService.isCharging)
            return "battery_charging_full";

        if (MatusBatteryService.isFull || pct >= 91)
            return "battery_full";

        if (pct <= 10)
            return "battery_alert";

        if (pct <= 25)
            return "battery_1_bar";

        if (pct <= 50)
            return "battery_2_bar";

        if (pct <= 75)
            return "battery_3_bar";

        return "battery_4_bar";
    }
    readonly property color iconColor: {
        if (lowBattery)
            return Theming.error;

        if (MatusBatteryService.isFull)
            return Theming.tertiary;

        if (MatusBatteryService.isCharging)
            return Theming.secondary;

        return Theming.primary;
    }

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: root.iconName
                    color: root.iconColor
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusBatteryService.percentage + "%"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    font.bold: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Text {
                text: "Status: " + MatusBatteryService.status
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

            Text {
                text: "Time: " + MatusBatteryService.timeRemaining
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

            Text {
                visible: MatusBatteryService.cycleCount >= 0
                text: "Cycle count: " + MatusBatteryService.cycleCount
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }
        }
    }

    Row {
        id: row

        spacing: Theming.spacingSm

        Text {
            text: root.iconName
            color: root.iconColor
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
        }

        Text {
            text: MatusBatteryService.percentage + "%"
            color: root.iconColor
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
        }
    }
}
