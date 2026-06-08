import QtQuick
import qs.Core
import qs.Components

MatusIconButton {
    iconName: Theming.currentTheme === "dark" ? "dark_mode" : "light_mode"
    // Slightly smaller than standard iconCircleSize to fit the bar
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
    onClicked: Theming.toggleTheme()
}
