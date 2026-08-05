pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    title: "Background Widget Settings"
    showBackButton: true

    onBackClicked: backRequested()

    VisualizerSettings {
        width: parent.width
    }
}
