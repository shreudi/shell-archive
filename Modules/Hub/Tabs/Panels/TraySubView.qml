pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    title: "System Tray Settings"
    isSubPage: true

    TraySettings {
        width: parent.width
    }
}
