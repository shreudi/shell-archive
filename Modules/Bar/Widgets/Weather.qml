import QtQuick
import qs.Core
import qs.Services
import qs.Components

MatusBarWidget {
    id: root

    implicitWidth: Theming.spacing * 6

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
