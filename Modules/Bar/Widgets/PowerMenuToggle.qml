import qs.Components.Bar
import qs.Core
import QtQuick

MatusBarIconWidget {
    iconName: "power_settings_new"
    onClicked: MatusOverlays.togglePowerMenu()
}
