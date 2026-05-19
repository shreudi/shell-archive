import QtQuick
import qs.Components
import qs.Core

MatusIconButton {
    property var controlCenter: null
    property var toggleFn: null

    iconName: "wifi"
    active: controlCenter && controlCenter.isOpen
    // Slightly smaller than standard iconCircleSize to fit the bar
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: toggleFn ? toggleFn() : (controlCenter && controlCenter.toggle())
}
