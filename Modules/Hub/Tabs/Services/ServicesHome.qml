pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubView {
    id: root

    signal nightLightSubViewRequested
    signal idleSubViewRequested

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

        iconName: "bedtime"
        title: "Night Light Settings"
        subtitle: "Configure night temperature, day temperature, and scheduled starts"
        onClicked: root.nightLightSubViewRequested()
    }

    HubNavRow {
        id: idleRow

        iconName: "schedule"
        title: "Idle Settings"
        subtitle: "Configure auto lock timer, screen off timeout, and auto suspend settings"
        onClicked: root.idleSubViewRequested()
    }
}
