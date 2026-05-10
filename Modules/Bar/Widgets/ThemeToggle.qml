import QtQuick
import qs.Core
import qs.Components

MatusIconButton {
    iconName: Theming.currentTheme === "dark" ? "light_mode" : "dark_mode"
    buttonSize: 26
    iconSize: 14
    onClicked: Theming.toggleTheme()
}
