pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    title: "Dock & Launcher"
    showBackButton: true

    onBackClicked: backRequested()

    DockSettings {
        width: parent.width
    }
}
