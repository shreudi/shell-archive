pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

HubView {
    id: root

    title: "Panels"

    function resetDropdowns() {
        barSettings.resetDropdowns();
    }

    BarSettings {
        id: barSettings

        width: parent.width
    }

    MatusDivider {}

    TraySettings {
        width: parent.width
    }

    MatusDivider {}

    DockSettings {
        width: parent.width
    }

    MatusDivider {}

    WorkspaceSettings {
        width: parent.width
    }

    MatusDivider {}

    NotificationSettings {
        width: parent.width
    }

    MatusDivider {}

    IdleSettings {
        width: parent.width
    }

    MatusDivider {}

    NightLightSettings {
        width: parent.width
    }
}
