import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarIconWidget {
    id: root

    widgetId: "notificationToggle"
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
        width: badgeText.implicitWidth + pad
        height: badgeHeight
        radius: height / 2
        color: Theming.error
        z: 2

        MatusText {
            id: badgeText

            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: MatusNotificationService.notificationCount > 99 ? "99+" : MatusNotificationService.notificationCount
            color: Theming.errorOn
            size: Theming.fontSizeSmallest
            weight: MatusText.Weight.Medium
        }
    }
}
