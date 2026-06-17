import QtQuick
import qs.Core
import qs.Components

MatusBarIconWidget {
    iconName: "power_settings_new"
    onClicked: MatusOverlays.togglePowerMenu()
}
