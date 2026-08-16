pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    required property HubState hubState

    title: "Night Light Settings"
    isSubPage: true

    NightLightSettings {
        width: parent.width
    }
}
