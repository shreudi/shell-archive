pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    title: "Appearance Settings"
    showBackButton: true

    onBackClicked: backRequested()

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
