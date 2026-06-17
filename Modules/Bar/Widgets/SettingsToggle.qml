import QtQuick
import qs.Core
import qs.Components

MatusIconButton {
    iconName: "settings"
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
    onClicked: MatusOverlays.toggleSettings()
}
