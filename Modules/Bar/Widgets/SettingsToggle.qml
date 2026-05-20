import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    property var settingsLoader: null

    iconName: "settings"
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: settingsLoader && settingsLoader.toggle()
}
