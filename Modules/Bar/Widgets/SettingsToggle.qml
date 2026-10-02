import QtQuick
import qs.Core
import qs.Modules.Bar.Components

MatusBarIconWidget {
    id: root

    iconName: "settings"
    onClicked: MatusOverlays.toggleHub()
}
