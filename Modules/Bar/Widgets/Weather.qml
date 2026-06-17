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

                MatusTooltipIcon {
                    icon: "location_on"
                }

                MatusTooltipText {
                    text: MatusWeatherService.location || "Unknown"
                    bold: true
                }
            }

            MatusTooltipText {
                text: MatusWeatherService.temperature + (MatusWeatherService.description ? "  ·  " + MatusWeatherService.description : "")
            }

            RowLayout {
                spacing: Theming.spacing

                MatusTooltipIcon {
                    icon: "thermostat"
                    color: Theming.surfaceVariantOn
                }

                MatusTooltipText {
                    text: "Feels " + MatusWeatherService.feelsLike
                    secondary: true
                }
            }

            RowLayout {
                spacing: Theming.spacing

                MatusTooltipIcon {
                    icon: "water_drop"
                    color: Theming.surfaceVariantOn
                }

                MatusTooltipText {
                    text: MatusWeatherService.humidity
                    secondary: true
                }

                MatusTooltipIcon {
                    icon: "air"
                    color: Theming.surfaceVariantOn
                    Layout.leftMargin: Theming.spacingSm
                }

                MatusTooltipText {
                    text: MatusWeatherService.windSpeed
                    secondary: true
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
            font.weight: Theming.fontWeightMedium
        }
    }
}
