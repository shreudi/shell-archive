pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubPageBase {
    id: root

    required property HubState hubState

    title: "Panels"
    titleIconName: "splitscreen"

    HubNavRow {
        id: barRow

        iconName: "splitscreen"
        title: "Bar Settings"
        subtitle: "Customize bar shape, height, width, and widgets layout"
        onClicked: root.hubState.openSubPage(1)
    }

    HubNavRow {
        id: trayRow

        iconName: "grid_view"
        title: "System Tray Settings"
        subtitle: "Configure compact tray view, hover reveal, and icon tint styling"
        onClicked: root.hubState.openSubPage(3)
    }

    HubNavRow {
        id: workspaceRow

        iconName: "apps"
        title: "Workspace Settings"
        subtitle: "Configure workspace indicator padding and minimum slots count"
        onClicked: root.hubState.openSubPage(4)
    }

    MatusDivider {}

    HubNavRow {
        id: dockRow

        iconName: "dock"
        title: "Dock & Launcher"
        subtitle: "Customize application dock pinning, icon styling, and launcher"
        onClicked: root.hubState.openSubPage(2)
    }
}
