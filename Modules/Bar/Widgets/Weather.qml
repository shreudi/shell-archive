import QtQuick
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarWidget {
    id: root

    Row {
        id: weatherRow

        spacing: Theming.spacingSm

        MatusIcon {
            text: MatusWeatherService.iconName
            color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
            font.pixelSize: Theming.fontSizeNormal
        }

        Text {
            text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
            color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesMedium
        }
    }
}
