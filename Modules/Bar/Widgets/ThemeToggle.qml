import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    iconName: Theming.currentTheme === "dark" ? "light_mode" : "dark_mode"
    buttonSize: 26
    iconSize: 14
    onClicked: Theming.toggleTheme()
}
