import QtQuick
import qs.Core
import qs.Components.Bar

MatusBarIconWidget {
    iconName: Theming.currentTheme === "dark" ? "dark_mode" : "light_mode"
    onClicked: Theming.toggleTheme()
}
