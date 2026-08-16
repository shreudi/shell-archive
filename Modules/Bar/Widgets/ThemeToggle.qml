import QtQuick
import qs.Core
import qs.Modules.Bar.Components

MatusBarIconWidget {
    iconName: Theming.currentTheme === "dark" ? "dark_mode" : "light_mode"
    onClicked: Theming.toggleTheme()
}
