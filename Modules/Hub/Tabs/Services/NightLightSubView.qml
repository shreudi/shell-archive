pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    title: "Night Light Settings"
    showBackButton: true

    onBackClicked: backRequested()

    NightLightSettings {
        width: parent.width
    }
}
