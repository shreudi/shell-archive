import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarIconWidget {
    id: root

    widgetId: "notificationToggle"
    iconName: MatusNotificationService.dndEnabled ? "notifications_paused" : "notifications"
    onClicked: {
        if (MatusConfig.bar.widgets.notifications.clickAction === "dashboard")
            MatusOverlays.toggleDashboard("notifications", root)
        else
            MatusOverlays.toggleNotifPanel()
    }

    Rectangle {
        id: badge

        // --- Badge Geometry ---
        readonly property real pad: Math.round(6 * Theming.paddingMultiplier)
        readonly property real badgeSize: Math.round(16 * Theming.paddingMultiplier)

        visible: MatusNotificationService.notificationCount > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: -Math.round(4 * Theming.paddingMultiplier)
        width: Math.max(height, badgeText.implicitWidth + pad)
        height: badgeSize
        radius: height / 2
        color: Theming.primary
        z: 2

        MatusText {
            id: badgeText

            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            features: ({
                    "tnum": 1
                })
            text: MatusNotificationService.notificationCount > 99 ? "99+" : MatusNotificationService.notificationCount
            color: Theming.primaryOn
            size: Theming.fontSizeSmallest
            weight: MatusText.Weight.Medium
        }
    }
}
