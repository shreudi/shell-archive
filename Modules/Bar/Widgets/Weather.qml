import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

MatusBarWidget {
    id: root

    implicitWidth: Theming.spacing * 6

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "location_on"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusWeatherService.location || "Unknown"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    font.weight: Theming.fontWeightDemiBold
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
                font.pixelSize: Theming.fontSizeSmallie
            }

            RowLayout {
                spacing: Theming.spacing

                Text {
                    text: "thermostat"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Feels " + MatusWeatherService.feelsLike
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            RowLayout {
                spacing: Theming.spacing

                Text {
                    text: "water_drop"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusWeatherService.humidity
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "air"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.leftMargin: Theming.spacingSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: MatusWeatherService.windSpeed
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }

    Row {
        id: weatherRow

        x: root.width > 0 ? (root.width - width) / 2 : 0
        spacing: Theming.spacingSm

        Text {
            text: MatusWeatherService.iconName
            color: Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightDemiBold
        }
    }
}
