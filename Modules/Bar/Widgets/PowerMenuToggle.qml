import QtQuick
import qs.Core
import qs.Components

MatusIconButton {
    property var powerMenuLoader: null

    iconName: "power_settings_new"
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
    onClicked: powerMenuLoader && powerMenuLoader.toggle()
}
