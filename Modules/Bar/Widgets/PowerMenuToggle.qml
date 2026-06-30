import QtQuick
import qs.Core
import qs.Components.Bar

MatusBarIconWidget {
    iconName: "power_settings_new"
    onClicked: MatusOverlays.togglePowerMenu()
}
