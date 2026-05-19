import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    iconName: Theming.currentTheme === "dark" ? "light_mode" : "dark_mode"
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: Theming.toggleTheme()
}
