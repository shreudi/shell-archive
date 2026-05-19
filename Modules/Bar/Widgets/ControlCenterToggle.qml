import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    property var controlCenter: null
    property var toggleFn: null

    iconName: "wifi"
    active: controlCenter && controlCenter.isOpen
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: toggleFn ? toggleFn() : (controlCenter && controlCenter.toggle())
}
