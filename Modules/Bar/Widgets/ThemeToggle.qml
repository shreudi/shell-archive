import qs.Components.Bar
import qs.Core
import QtQuick

MatusBarIconWidget {
    iconName: Theming.currentTheme === "dark" ? "dark_mode" : "light_mode"
    onClicked: Theming.toggleTheme()
}
