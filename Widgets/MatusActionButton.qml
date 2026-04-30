import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property string iconName: ""
    property int iconSize: 18
    property color iconColor: Theme.textPrimary
    property color backgroundColor: "transparent"
    property bool circular: true
    property int buttonSize: 32
    property var tooltipText: null
    property string tooltipSide: "bottom"

    signal clicked
    signal entered
    signal exited

    width: buttonSize
    height: buttonSize
    radius: Theme.cornerRadius
    color: backgroundColor

    MatusIcon {
        anchors.centerIn: parent
        iconName: root.iconName
        iconSize: root.iconSize
        color: root.iconColor
    }

    MatusStateLayer {
        disabled: !root.enabled
        stateColor: Theme.primary
        cornerRadius: root.radius
        tooltipText: root.tooltipText
        tooltipSide: root.tooltipSide
        onActionClicked: root.clicked()
        onActionEntered: root.entered()
        onActionExited: root.exited()
    }
}
