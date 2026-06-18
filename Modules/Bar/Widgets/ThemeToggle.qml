import QtQuick
import qs.Core
import qs.Components

MatusBarIconWidget {
    iconName: Theming.currentTheme === "dark" ? "dark_mode" : "light_mode"
    onClicked: Theming.toggleTheme()
}
