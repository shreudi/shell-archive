pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Services"
    titleIconName: "settings"

    NotificationSettings {
        width: parent.width
    }

    WeatherSettings {
        width: parent.width
    }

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
        last: true
        iconName: "schedule"
        title: "Idle Settings"
        subtitle: "Configure auto lock timer, screen off timeout, and auto suspend settings"
        onClicked: root.hubState.openSubPage(2)
    }
}
