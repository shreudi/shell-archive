import QtQuick
import qs.Core
import qs.Modules.Bar.Components

MatusBarIconWidget {
    id: root

    active: true // always active
    leapOnActiveHover: true
    iconName: "settings"
    onClicked: MatusOverlays.toggleHub()
}
