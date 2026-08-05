pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    title: "System Tray Settings"
    showBackButton: true

    onBackClicked: backRequested()

    TraySettings {
        width: parent.width
    }
}
