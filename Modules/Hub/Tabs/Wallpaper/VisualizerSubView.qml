pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    title: "Background Widget Settings"
    isSubPage: true

    VisualizerSettings {
        width: parent.width
    }
}
