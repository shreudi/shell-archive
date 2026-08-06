pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubView {
    id: root

    signal barSubViewRequested
    signal traySubViewRequested
    signal workspaceSubViewRequested
    signal dockSubViewRequested

    title: "Panels"
    titleIconName: "splitscreen"

    HubNavRow {
        id: barRow

        iconName: "splitscreen"
        title: "Bar Settings"
        subtitle: "Customize bar shape, height, width, and widgets layout"
        onClicked: root.barSubViewRequested()
    }

    HubNavRow {
        id: trayRow

        iconName: "grid_view"
        title: "System Tray Settings"
        subtitle: "Configure compact tray view, hover reveal, and icon tint styling"
        onClicked: root.traySubViewRequested()
    }

    HubNavRow {
        id: workspaceRow

        iconName: "apps"
        title: "Workspace Settings"
        subtitle: "Configure workspace indicator padding and minimum slots count"
        onClicked: root.workspaceSubViewRequested()
    }

    MatusDivider {}

    HubNavRow {
        id: dockRow

        iconName: "dock"
        title: "Dock & Launcher"
        subtitle: "Customize application dock pinning, icon styling, and launcher"
        onClicked: root.dockSubViewRequested()
    }
}
