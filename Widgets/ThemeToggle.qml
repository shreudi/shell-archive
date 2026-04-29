import QtQuick
import qs.Common
import qs.Widgets

Item {
    id: root

    property real widgetHeight: Theme.widgetHeight

    width: childrenRect.width
    height: widgetHeight

    MatusIcon {
        id: toggleIcon
        anchors.centerIn: parent
        iconSize: widgetHeight * 0.6
        color: Theme.textPrimary
        iconName: MatushellColors.currentTheme === "dark" ? "light_mode" : "dark_mode"
        filled: false

        Behavior on color {
            ColorAnimation {
                duration: Theme.mediumDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: MatushellColors.toggleTheme()
    }
}