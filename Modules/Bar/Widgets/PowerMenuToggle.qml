import QtQuick
import qs.Core
import qs.Modules.Bar.Components

MatusBarIconWidget {
    iconName: "power_settings_new"
    onClicked: MatusOverlays.togglePowerMenu()
}
