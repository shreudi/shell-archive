import QtQuick
import qs.Core
import qs.Services
import qs.Components

MatusIconButton {
    iconName: MatusIdleService.idleInhibited ? "coffee" : "flashlight_off"
    // Slightly smaller than standard iconCircleSize to fit the bar
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
    onClicked: MatusIdleService.toggle()
}
