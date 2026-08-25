pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Services"
    titleIconName: "settings"

    NotificationSettings {
        width: parent.width
    }

    MatusDivider {}

    WeatherSettings {
        width: parent.width
    }

    MatusDivider {}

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
