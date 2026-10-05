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
        id: islandRow

        first: false
        last: false
        iconName: "pill"
        title: "Dynamic Island Settings"
        subtitle: "Configure island add-on widgets"
        onClicked: root.hubState.openSubPage(9)
    }

    HubNavRow {
        id: clockRow

        first: false
        last: false
        iconName: "schedule"
        title: "Clock Settings"
        subtitle: "Time format, material pill style, and date display"
        onClicked: root.hubState.openSubPage(2)
    }

    HubNavRow {
        id: weatherRow

        first: false
        last: false
        iconName: "partly_cloudy_day"
        title: "Weather Settings"
        subtitle: "Weather location and bar widget icon side"
        onClicked: root.hubState.openSubPage(7)
    }

    HubNavRow {
        id: trayRow

        first: false
        last: false
        iconName: "grid_view"
        title: "System Tray Settings"
        subtitle: "Configure compact tray view, hover reveal, and icon tint styling"
        onClicked: root.hubState.openSubPage(4)
    }

    HubNavRow {
        id: workspaceRow

        first: false
        last: false
        iconName: "apps"
        title: "Workspace Settings"
        subtitle: "Configure workspace indicator padding and minimum slots count"
        onClicked: root.hubState.openSubPage(5)
    }

    HubNavRow {
        id: systemMonitorRow

        first: false
        last: false
        iconName: "memory"
        title: "System Monitor Settings"
        subtitle: "Configure monitor ring style, visibility, and warning thresholds"
        onClicked: root.hubState.openSubPage(6)
    }

    HubNavRow {
        id: activeWindowRow

        first: false
        last: false
        iconName: "desktop_windows"
        title: "Active Window Settings"
        subtitle: "Configure active window label display mode and text alignment"
        onClicked: root.hubState.openSubPage(10)
    }

    HubNavRow {
        id: visualiserRow

        first: false
        last: false
        iconName: "graphic_eq"
        title: "Visualiser Settings"
        subtitle: "Configure bar audio visualiser pill width"
        onClicked: root.hubState.openSubPage(8)
    }

    HubNavRow {
        id: mediaPlayerRow

        first: false
        last: false
        iconName: "music_note"
        title: "Media Player Settings"
        subtitle: "Configure media player progress ring style"
        onClicked: root.hubState.openSubPage(12)
    }

    HubNavRow {
        id: powerProfileRow

        first: false
        last: false
        iconName: "battery_charging_full"
        title: "Power Profile Settings"
        subtitle: "Configure widget style and battery/profile indicator display"
        onClicked: root.hubState.openSubPage(13)
    }

    HubNavRow {
        id: powerMenuRow

        first: false
        last: false
        iconName: "power_settings_new"
        title: "Power Menu Settings"
        subtitle: "Configure the bar power toggle look style"
        onClicked: root.hubState.openSubPage(11)
    }

    HubNavRow {
        id: controlCenterRow

        first: false
        last: false
        iconName: "tune"
        title: "Control Center Settings"
        subtitle: "Configure the bar control center toggle look style"
        onClicked: root.hubState.openSubPage(14)
    }

    HubNavRow {
        id: osIconRow

        first: false
        last: true
        iconName: "dvr"
        title: "OS Icon Settings"
        subtitle: "Configure the bar OS icon source, look style, and tint"
        onClicked: root.hubState.openSubPage(15)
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
        onClicked: root.hubState.openSubPage(3)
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
        onClicked: root.hubState.openSubPage(16)
    }
}
