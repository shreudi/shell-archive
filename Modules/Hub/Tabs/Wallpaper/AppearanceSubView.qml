pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    required property HubState hubState

    title: "Appearance Settings"
    isSubPage: true

    AppearanceSettings {
        width: parent.width
    }

    MatusDivider {}

    ScalingSettings {
        width: parent.width
    }

    MatusDivider {}

    TransparencySettings {
        width: parent.width
    }

    MatusDivider {}

    AnimationSettings {
        width: parent.width
    }
}
