import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

MatusBarWidget {
    id: root

    implicitWidth: Theming.spacing * 6

    tooltipContent: Component {
        MatusTooltipContent {
            MatusTooltipRow {
                icon: "location_on"
                label: MatusWeatherService.location || "Unknown"
            }

            MatusTooltipText {
                text: MatusWeatherService.temperature + (MatusWeatherService.description ? "  ·  " + MatusWeatherService.description : "")
            }

            MatusTooltipRow {
                icon: "thermostat"
                iconColor: Theming.surfaceVariantOn
                label: "Feels " + MatusWeatherService.feelsLike
                labelColor: Theming.surfaceVariantOn
            }

            RowLayout {
                spacing: Theming.spacing

                MatusTooltipRow {
                    icon: "water_drop"
                    iconColor: Theming.surfaceVariantOn
                    label: MatusWeatherService.humidity
                    labelColor: Theming.surfaceVariantOn
                }

                MatusTooltipRow {
                    icon: "air"
                    iconColor: Theming.surfaceVariantOn
                    label: MatusWeatherService.windSpeed
                    labelColor: Theming.surfaceVariantOn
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
