pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

HubView {
    title: "Services"

    NotificationSettings {
        width: parent.width
    }

    MatusDivider {}

    NightLightSettings {
        width: parent.width
    }

    MatusDivider {}

    IdleSettings {
        width: parent.width
    }

    MatusDivider {}

    WeatherSettings {
        width: parent.width
    }
}
