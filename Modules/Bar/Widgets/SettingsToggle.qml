import QtQuick
import qs.Core
import qs.Modules.Bar.Components

MatusBarIconWidget {
    iconName: "settings"
    onClicked: MatusOverlays.toggleHub()
}
