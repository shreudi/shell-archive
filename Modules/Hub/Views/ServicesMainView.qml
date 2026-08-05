pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Components.Visual

HubView {
    id: root

    signal nightLightSubViewRequested
    signal idleSubViewRequested

    title: "Services"

    NotificationSettings {
        width: parent.width
    }

    MatusDivider {}

    WeatherSettings {
        width: parent.width
    }

    MatusDivider {}

    MatusSettingsRow {
        id: nightLightRow

        iconName: "bedtime"
        title: "Night Light Settings"
        subtitle: "Configure night temperature, day temperature, and scheduled starts"
        active: true

        MatusIcon {
            text: "chevron_right"
            color: Theming.primary
            font.pixelSize: Theming.iconSize
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
            visible: clickAreaNightLight.containsMouse
        }

        MatusRipple {
            id: rippleNightLight

            anchors.fill: parent
            cornerRadius: parent.radius
            clip: true
        }

        MouseArea {
            id: clickAreaNightLight

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: function (mouse) {
                rippleNightLight.triggerRipple(mouse.x, mouse.y);
                Qt.callLater(function () {
                    root.nightLightSubViewRequested();
                });
            }
        }
    }

    MatusSettingsRow {
        id: idleRow

        iconName: "schedule"
        title: "Idle Settings"
        subtitle: "Configure auto lock timer, screen off timeout, and auto suspend settings"
        active: true

        MatusIcon {
            text: "chevron_right"
            color: Theming.primary
            font.pixelSize: Theming.iconSize
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
            visible: clickAreaIdle.containsMouse
        }

        MatusRipple {
            id: rippleIdle

            anchors.fill: parent
            cornerRadius: parent.radius
            clip: true
        }

        MouseArea {
            id: clickAreaIdle

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: function (mouse) {
                rippleIdle.triggerRipple(mouse.x, mouse.y);
                Qt.callLater(function () {
                    root.idleSubViewRequested();
                });
            }
        }
    }
}
