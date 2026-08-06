import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarPillWidget {
    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        font.pixelSize: Theming.fontSizeNormal
        text: MatusWeatherService.iconName
        color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
        color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesMedium
    }
}
