pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    required property HubState hubState

    title: "Dock & Launcher"
    isSubPage: true

    DockSettings {
        width: parent.width
    }
}
