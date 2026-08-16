pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    required property HubState hubState

    title: "Workspace Settings"
    isSubPage: true

    WorkspaceSettings {
        width: parent.width
    }
}
