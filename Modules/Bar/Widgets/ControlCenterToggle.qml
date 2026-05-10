import QtQuick
import qs.Core
import qs.Components

MatusIconButton {
    property var controlCenter: null

    iconName: "settings"
    active: controlCenter && controlCenter.isOpen
    buttonSize: 26
    iconSize: 14
    onClicked: controlCenter && controlCenter.toggle()
}
