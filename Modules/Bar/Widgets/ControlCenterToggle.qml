import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    property var controlCenter: null
    property var toggleFn: null

    iconName: "wifi"
    active: controlCenter && controlCenter.isOpen
    buttonSize: 26
    iconSize: 14
    onClicked: toggleFn ? toggleFn() : (controlCenter && controlCenter.toggle())
}
