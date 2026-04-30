import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property real widgetHeight: Theme.widgetHeight

    width: widgetHeight
    height: widgetHeight
    radius: width / 2

    MatusIcon {
        id: toggleIcon
        anchors.centerIn: parent
        iconSize: widgetHeight * 0.6
        color: Theme.textPrimary
        iconName: MatushellColors.currentTheme === "dark" ? "light_mode" : "dark_mode"
        filled: false

        Behavior on color {
            MatusColorAnim {
                duration: Theme.mediumDuration
            }
        }
    }

    MatusStateLayer {
        stateColor: Theme.textPrimary
        cornerRadius: root.radius
        enableRipple: false
        onClicked: MatushellColors.toggleTheme()
    }
}
