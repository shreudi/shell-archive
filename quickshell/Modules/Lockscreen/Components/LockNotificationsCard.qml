pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components as NotifComponents

// Translucent glass notification deck for the lockscreen: displays recent
// notifications as stacked glass cards with app icon, header, summary, and preview.
Item {
    id: root

    // --- Public API ---
    readonly property var activeItems: MatusNotificationService.notifications.length > 0 ? MatusNotificationService.notifications : MatusNotificationService.historyList
    readonly property int totalCount: root.activeItems.length
    readonly property var displayItems: root.activeItems.slice(0, 3)
    readonly property bool hasNotifications: root.totalCount > 0

    // --- Functions ---
    function formatTimeAgo(ts) {
        if (!ts)
            return "now";
        var diff = Date.now() - ts;
        var mins = Math.floor(diff / 60000);
        if (mins < 1)
            return "now";
        if (mins < 60)
            return mins + "m ago";
        var hrs = Math.floor(mins / 60);
        if (hrs < 24)
            return hrs + "h ago";
        return Math.floor(hrs / 24) + "d ago";
    }

    // --- Layout & Geometry ---
    implicitWidth: Math.round(360 * Theming.paddingMultiplier)
    implicitHeight: notifColumn.implicitHeight
    width: implicitWidth
    height: implicitHeight
    visible: root.hasNotifications

    ColumnLayout {
        id: notifColumn

        anchors.fill: parent
        spacing: Math.round(10 * Theming.spacingMultiplier)

        Repeater {
            model: root.displayItems

            delegate: Rectangle {
                required property var modelData
                required property int index

                Layout.fillWidth: true
                implicitHeight: cardContent.implicitHeight + Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusMd
                color: Theming.withAlpha(Theming.surfaceContainer, 0.45)
                border.width: 1
                border.color: Theming.withAlpha(Theming.outlineVariant, 0.2)

                ColumnLayout {
                    id: cardContent

                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    // Header row: App icon + App Name + Timestamp
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        NotifComponents.NotificationIcon {
                            Layout.preferredWidth: Math.round(24 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(24 * Theming.paddingMultiplier)
                            Layout.alignment: Qt.AlignVCenter
                            notifData: modelData
                            squircle: true
                        }

                        MatusText {
                            text: (modelData.displayAppName || modelData.appName || "Notification").toUpperCase()
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.DemiBold
                            elide: Text.ElideRight
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusText {
                            text: root.formatTimeAgo(modelData.createdAt || modelData.timestamp)
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            size: Theming.fontSizeSmallest
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    // Summary / Title
                    MatusText {
                        visible: (modelData.summary || "") !== ""
                        text: modelData.summary || ""
                        color: Theming.surfaceOn
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        Layout.fillWidth: true
                    }

                    // Body preview
                    MatusText {
                        visible: (modelData.body || "") !== ""
                        text: modelData.body || ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        size: Theming.fontSizeSmallie
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }
        }

        // Pill badge when there are more notifications in the queue
        Rectangle {
            visible: root.totalCount > 3
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: pillText.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
            implicitHeight: Math.round(28 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.55)
            border.width: 1
            border.color: Theming.withAlpha(Theming.outlineVariant, 0.2)

            MatusText {
                id: pillText

                anchors.centerIn: parent
                text: "+" + (root.totalCount - 3) + " more notifications"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                size: Theming.fontSizeSmallie
                weight: MatusText.Weight.Medium
            }
        }
    }
}
