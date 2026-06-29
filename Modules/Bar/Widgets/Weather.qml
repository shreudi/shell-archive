import qs.Components.Bar
import qs.Core
import qs.Services
import QtQuick

MatusBarWidget {
    id: root

    Row {
        id: weatherRow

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
