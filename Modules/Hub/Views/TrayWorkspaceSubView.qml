pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

HubView {
    id: root

    signal backRequested

    title: "System Tray & Workspaces"
    showBackButton: true

    onBackClicked: backRequested()

    TraySettings {
        width: parent.width
    }

    MatusDivider {}

    WorkspaceSettings {
        width: parent.width
    }
}
