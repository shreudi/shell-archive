import QtQuick
import qs.Core
import qs.Components

MatusIconButton {
    iconName: Theming.currentTheme === "dark" ? "light_mode" : "dark_mode"
    // Slightly smaller than standard iconCircleSize to fit the bar
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: Theming.toggleTheme()
}
