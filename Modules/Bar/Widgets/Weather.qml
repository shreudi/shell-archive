import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarPillWidget {
    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        font.pixelSize: Theming.fontSizeNormal
        text: MatusWeatherService.iconName
        color: Theming.primary
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesMedium
    }
}
