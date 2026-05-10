import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core
import qs.Services

MouseArea {
    id: root

    hoverEnabled: true
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: weatherRow.implicitWidth
    implicitHeight: weatherRow.implicitHeight

    Row {
        id: weatherRow

        spacing: Theming.spacingSm

        Text {
            text: MatusWeatherService.iconName
            color: Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
        }

    }

    MatusTooltip {

        contentComponent: Component {
            ColumnLayout {
                spacing: Theming.spacingSm
                opacity: 0
                Component.onCompleted: opacity = 1

                RowLayout {
                    spacing: Theming.spacingSm

                    Text {
                        text: "location_on"
                        color: Theming.primary
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: MatusWeatherService.location || "Unknown"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        font.bold: true
                        Layout.alignment: Qt.AlignVCenter
                    }

                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theming.outlineVariant
                }

                Text {
                    text: MatusWeatherService.temperature + (MatusWeatherService.description ? "  ·  " + MatusWeatherService.description : "")
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

                RowLayout {
                    spacing: Theming.spacing

                    Text {
                        text: "thermostat"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "Feels " + MatusWeatherService.feelsLike
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                }

                RowLayout {
                    spacing: Theming.spacing

                    Text {
                        text: "water_drop"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: MatusWeatherService.humidity
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "air"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeSm
                        Layout.leftMargin: Theming.spacingSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: MatusWeatherService.windSpeed
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }

                }

            }

        }

    }

}
