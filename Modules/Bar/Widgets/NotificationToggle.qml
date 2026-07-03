import QtQuick
import qs.Core
import qs.Services
import qs.Components.Bar

MatusBarIconWidget {
    id: root

    iconName: MatusNotificationService.dndEnabled ? "do_not_disturb_on" : "notifications"
    active: MatusNotificationService.dndEnabled
    onClicked: MatusOverlays.toggleNotifications()

    Rectangle {
        id: badge

        visible: MatusNotificationService.notificationCount > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -2
        anchors.topMargin: -2
        width: badgeText.implicitWidth + 8
        height: 16
        radius: 8
        color: Theming.error
        z: 2

        Text {
            id: badgeText

            anchors.centerIn: parent
            text: MatusNotificationService.notificationCount > 99 ? "99+" : MatusNotificationService.notificationCount
            color: Theming.errorOn
            font.family: Theming.fontFamily
            font.pixelSize: 10
            font.variableAxes: Theming.fontAxesBold
        }
    }
}
