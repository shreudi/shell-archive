import QtQuick
import qs.Core
import qs.Components.Bar

MatusBarIconWidget {
    iconName: "settings"
    onClicked: MatusOverlays.toggleSettings()
}
