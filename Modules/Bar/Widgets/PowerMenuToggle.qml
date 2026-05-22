import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    property var powerMenuLoader: null

    iconName: "power_settings_new"
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: powerMenuLoader && powerMenuLoader.toggle()
}
