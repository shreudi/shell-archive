import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    property var controlCenter: null

    iconName: "wifi"
    active: controlCenter && controlCenter.isOpen
    buttonSize: 26
    iconSize: 14
    onClicked: controlCenter && controlCenter.toggle()
}
