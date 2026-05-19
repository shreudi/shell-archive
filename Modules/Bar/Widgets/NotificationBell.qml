import QtQuick
import qs.Components
import qs.Core
import qs.Services

MatusIconButton {
    id: root

    property var notificationList: null
    property bool _notifActive: MatusNotificationService.notificationCount >= 0

    iconName: MatusNotificationService.dndEnabled ? "do_not_disturb_on" : "notifications"
    active: MatusNotificationService.notificationCount > 0 || MatusNotificationService.dndEnabled
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSize
    onClicked: notificationList && notificationList.toggle()

    Rectangle {
        id: badge

        visible: MatusNotificationService.notificationCount > 0 && !MatusNotificationService.dndEnabled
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
            font.weight: Font.Bold
        }

    }

}
