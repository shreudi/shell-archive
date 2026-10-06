pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Panels"
    titleIconName: "dock"

    // Drawer Section
    HubSectionHeader {
        first: true
        text: "Drawer Settings"
    }

    HubNavRow {
        id: dockRow

        first: true
        last: true
        iconName: "dock"
        title: "Dock & Launcher"
        subtitle: "Customize application dock pinning, icon styling, and launcher"
        onClicked: root.hubState.openSubPage(1)
    }

    // Lockscreen Section
    HubSectionHeader {
        first: false
        text: "Lockscreen Settings"
    }

    HubNavRow {
        id: lockscreenRow

        first: true
        last: true
        iconName: "lock"
        title: "Lockscreen"
        subtitle: "Customize lockscreen widgets, clock, notifications, tools, and power"
        onClicked: root.hubState.openSubPage(2)
    }
}
