import QtQuick
import qs.Core
import qs.Services
import qs.Modules.Bar.Components

MatusBarIconWidget {
    id: root

    active: true // always active
    leapOnActiveHover: true
    iconName: MatusNotificationService.dndEnabled ? "notifications_paused" : "notifications"
    onClicked: MatusOverlays.toggleNotifPanel()

    Rectangle {
        id: badge

        // --- Badge Geometry ---
        readonly property real pad: Math.round(8 * Theming.paddingMultiplier)
        readonly property real badgeHeight: Math.round(16 * Theming.paddingMultiplier)

        visible: MatusNotificationService.notificationCount > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -Math.round(2 * Theming.paddingMultiplier)
        anchors.topMargin: -Math.round(2 * Theming.paddingMultiplier)
        width: badgeText.implicitWidth + pad
        height: badgeHeight
        radius: height / 2
        color: Theming.error
        z: 2

        Text {
            id: badgeText

            anchors.centerIn: parent
            text: MatusNotificationService.notificationCount > 99 ? "99+" : MatusNotificationService.notificationCount
            color: Theming.errorOn
            font.family: Theming.fontFamily
            font.pixelSize: Math.round(10 * Theming.fontMultiplier)
            font.variableAxes: Theming.fontAxesBold
        }
    }
}
