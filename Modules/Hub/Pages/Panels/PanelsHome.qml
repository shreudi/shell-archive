pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Panels"
    titleIconName: "splitscreen"

    // Bar Section
    HubSectionHeader {
        first: true
        text: "Bar Settings"
    }

    HubNavRow {
        id: barRow

        first: true
        last: false
        iconName: "splitscreen"
        title: "Bar Settings"
        subtitle: "Customize bar shape, height, width, and widgets layout"
        onClicked: root.hubState.openSubPage(1)
    }

    HubNavRow {
        id: trayRow

        first: false
        last: false
        iconName: "grid_view"
        title: "System Tray Settings"
        subtitle: "Configure compact tray view, hover reveal, and icon tint styling"
        onClicked: root.hubState.openSubPage(3)
    }

    HubNavRow {
        id: workspaceRow

        first: false
        last: false
        iconName: "apps"
        title: "Workspace Settings"
        subtitle: "Configure workspace indicator padding and minimum slots count"
        onClicked: root.hubState.openSubPage(4)
    }

    HubNavRow {
        id: systemMonitorRow

        first: false
        last: true
        iconName: "memory"
        title: "System Monitor Settings"
        subtitle: "Configure monitor ring style, visibility, and warning thresholds"
        onClicked: root.hubState.openSubPage(5)
    }

    // Drawer Section
    HubSectionHeader {
        first: false
        text: "Drawer Settings"
    }

    HubNavRow {
        id: dockRow

        first: true
        last: true
        iconName: "dock"
        title: "Dock & Launcher"
        subtitle: "Customize application dock pinning, icon styling, and launcher"
        onClicked: root.hubState.openSubPage(2)
    }
}
