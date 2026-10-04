pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components as NotifComponents

// Clean notification summary card for the lockscreen: app icon plus title
// per entry, bodies deliberately omitted so message contents never leak
// pre-auth. Parent feeds recent history; titles only.
Rectangle {
    id: root

    // --- Public API ---
    property var items: []
    property int totalCount: 0

    implicitWidth: Math.round(340 * Theming.paddingMultiplier)
    implicitHeight: content.implicitHeight + Math.round(28 * Theming.paddingMultiplier)
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surface, 0.3)

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        // Header with unread count
        MatusText {
            text: "Notifications" + (root.totalCount > 0 ? " (" + root.totalCount + ")" : "")
            color: Theming.surfaceOn
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.DemiBold
            Layout.fillWidth: true
        }

        Repeater {
            model: root.items

            delegate: RowLayout {
                required property var modelData

                Layout.fillWidth: true
                spacing: Math.round(10 * Theming.spacingMultiplier)

                NotifComponents.NotificationIcon {
                    Layout.preferredWidth: Math.round(34 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(34 * Theming.paddingMultiplier)
                    Layout.alignment: Qt.AlignVCenter
                    notifData: modelData
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    MatusText {
                        text: modelData.displayAppName || modelData.appName || ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        size: Theming.fontSizeSmallie
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: modelData.summary || ""
                        color: Theming.surfaceOn
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
