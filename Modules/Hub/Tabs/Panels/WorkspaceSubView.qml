pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    title: "Workspace Settings"
    isSubPage: true

    WorkspaceSettings {
        width: parent.width
    }
}
