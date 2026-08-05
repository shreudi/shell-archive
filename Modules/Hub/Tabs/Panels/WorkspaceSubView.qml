pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    title: "Workspace Settings"
    showBackButton: true

    onBackClicked: backRequested()

    WorkspaceSettings {
        width: parent.width
    }
}
