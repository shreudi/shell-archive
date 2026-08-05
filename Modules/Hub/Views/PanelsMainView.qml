pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Components.Visual

HubView {
    id: root

    signal barSubViewRequested
    signal dockSubViewRequested

    title: "Panels"

    MatusSettingsRow {
        iconName: "splitscreen"
        title: "Bar & Widgets"
        subtitle: "Customize bar position, margins, tray, and workspaces layout"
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
            visible: clickAreaBar.containsMouse
        }

        MatusRipple {
            id: rippleBar

            anchors.fill: parent
            cornerRadius: parent.radius
            clip: true
        }

        MouseArea {
            id: clickAreaBar

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: function (mouse) {
                rippleBar.triggerRipple(mouse.x, mouse.y);
                Qt.callLater(function () {
                    root.barSubViewRequested();
                });
            }
        }
    }

    MatusDivider {}

    MatusSettingsRow {
        iconName: "dock"
        title: "Dock & Launcher"
        subtitle: "Customize application dock pinning, icon styling, and launcher"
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
            visible: clickAreaDock.containsMouse
        }

        MatusRipple {
            id: rippleDock

            anchors.fill: parent
            cornerRadius: parent.radius
            clip: true
        }

        MouseArea {
            id: clickAreaDock

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: function (mouse) {
                rippleDock.triggerRipple(mouse.x, mouse.y);
                Qt.callLater(function () {
                    root.dockSubViewRequested();
                });
            }
        }
    }
}
