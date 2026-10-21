pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Dynamic Island Notification indicator glance:
// Glyphy bell icon with unread count text reflecting active notifications.
Item {
    id: root

    // --- Public API ---
    readonly property int count: MatusNotificationService.notificationCount
    readonly property bool dnd: MatusNotificationService.dndEnabled
    readonly property string notifIcon: dnd ? "notifications_paused" : "notifications"

    // --- Layout & Geometry ---
    implicitWidth: contentRow.implicitWidth
    implicitHeight: contentRow.implicitHeight
    width: implicitWidth
    height: implicitHeight

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: MatusOverlays.toggleNotifPanel()
    }

    RowLayout {
        id: contentRow

        anchors.centerIn: parent
        spacing: Math.round(4 * Theming.spacingMultiplier)

        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: Theming.iconSize
            text: root.notifIcon
            color: Theming.primary

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }

        MatusText {
            visible: root.count > 0
            Layout.alignment: Qt.AlignVCenter
            verticalAlignment: Text.AlignVCenter
            text: root.count > 99 ? "99+" : String(root.count)
            color: Theming.surfaceOn
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            features: ({
                    "tnum": 1
                })
        }
    }
}
