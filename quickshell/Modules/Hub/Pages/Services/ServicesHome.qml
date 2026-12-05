pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Services.Components

HubPageBase {
    id: root

    title: "Services"

    ClockFormatSettings {}

    WeatherSettings {}

    HubSectionHeader {
        text: "System Services"
    }

    HubNavRow {
        first: true
        last: false
        iconName: "bedtime"
        title: "Night Light Settings"
        subtitle: "Configure night temperature, day temperature, and scheduled starts"
        onClicked: root.hubState.openSubPage(1)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "schedule"
        title: "Idle Settings"
        subtitle: "Configure auto lock timer, screen off timeout, and auto suspend settings"
        onClicked: root.hubState.openSubPage(2)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "sports_esports"
        title: "Game Mode Settings"
        subtitle: "Configure shell features, direct scanout, and Hyprland performance overrides"
        onClicked: root.hubState.openSubPage(3)
    }

    HubNavRow {
        first: false
        last: true
        iconName: "videocam"
        title: "Recording Settings"
        subtitle: "Configure recording framerate, quality, and encoder preset"
        onClicked: root.hubState.openSubPage(4)
    }

    HubSectionHeader {
        text: "Notifications & OSD"
    }

    HubNavRow {
        first: true
        last: false
        iconName: "notifications"
        title: "Notification Settings"
        subtitle: "Popup position, do not disturb, fullscreen behavior, and sound effects"
        onClicked: root.hubState.openSubPage(5)
    }

    // OSD fullscreen toggle
    MatusToggleRow {
        first: false
        last: true
        iconName: "fullscreen"
        title: "Show OSD in fullscreen"
        subtitle: !enabled ? "Unavailable while Game Mode hides shell on fullscreen" : (checked ? "OSD appears in fullscreen" : "OSD hidden while in fullscreen")
        active: checked
        checked: MatusConfig.appearance.osdFullscreenPopups
        enabled: !MatusGamemodeService.isLocked("fullscreen")
        onToggled: {
            MatusConfig.appearance.osdFullscreenPopups = !MatusConfig.appearance.osdFullscreenPopups
            MatusLogger.log("Set", "Fullscreen OSD " + (MatusConfig.appearance.osdFullscreenPopups ? "enabled" : "disabled"))
        }
    }
}
