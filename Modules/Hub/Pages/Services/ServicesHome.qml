pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Services"
    titleIconName: "settings"

    HubSectionHeader {
        first: false
        text: "System Services"
    }

    HubNavRow {
        id: nightLightRow

        first: true
        last: false
        iconName: "bedtime"
        title: "Night Light Settings"
        subtitle: "Configure night temperature, day temperature, and scheduled starts"
        onClicked: root.hubState.openSubPage(1)
    }

    HubNavRow {
        id: idleRow

        first: false
        last: false
        iconName: "schedule"
        title: "Idle Settings"
        subtitle: "Configure auto lock timer, screen off timeout, and auto suspend settings"
        onClicked: root.hubState.openSubPage(2)
    }

    HubNavRow {
        id: gamemodeRow

        first: false
        last: true
        iconName: "sports_esports"
        title: "Game Mode Settings"
        subtitle: "Configure shell features, direct scanout, and Hyprland performance overrides"
        onClicked: root.hubState.openSubPage(3)
    }

    NotificationSettings {
        width: parent.width
    }
}
