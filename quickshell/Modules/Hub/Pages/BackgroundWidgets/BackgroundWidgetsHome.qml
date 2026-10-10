pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Background Widgets"
    titleIconName: "widgets"

    // --- Desktop Canvas Overview ---
    HubSectionHeader {
        first: true
        text: "Desktop Canvas"
    }

    MatusConnectedRow {
        first: true
        last: true
        interactive: false
        iconName: "desktop_windows"
        title: "Canvas interaction"
        subtitle: "Widgets render directly on the wallpaper. Right-click any widget on the desktop to toggle drag lock."
    }

    // --- Time & Weather Section ---
    HubSectionHeader {
        first: false
        text: "Time & Weather"
    }

    HubNavRow {
        first: true
        last: false
        iconName: "schedule"
        title: "Clock"
        subtitle: "Cookie, Pixel, and Stacked clock widgets"
        active: MatusConfig.backgroundWidgets.clock.cookie.enabled || MatusConfig.backgroundWidgets.clock.pixel.enabled || MatusConfig.backgroundWidgets.clock.stacked.enabled
        onClicked: root.hubState.openSubPage(1)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "partly_cloudy_day"
        title: "Weather"
        subtitle: "Weather pill and detailed weather card"
        active: MatusConfig.backgroundWidgets.weather.pill.enabled || MatusConfig.backgroundWidgets.weather.card.enabled
        onClicked: root.hubState.openSubPage(2)
    }

    HubNavRow {
        first: false
        last: true
        iconName: "widgets"
        title: "At a Glance"
        subtitle: "Greeting, date, and rotating status line"
        active: MatusConfig.backgroundWidgets.atAGlance.enabled
        onClicked: root.hubState.openSubPage(3)
    }

    // --- Productivity Section ---
    HubSectionHeader {
        first: false
        text: "Productivity"
    }

    HubNavRow {
        first: true
        last: false
        iconName: "calendar_month"
        title: "Calendar"
        subtitle: "Month view and card size layouts"
        active: MatusConfig.backgroundWidgets.calendar.enabled
        onClicked: root.hubState.openSubPage(4)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "checklist"
        title: "Todo Checklist"
        subtitle: "Task checklist with interactive check items"
        active: MatusConfig.backgroundWidgets.todo.enabled
        onClicked: root.hubState.openSubPage(5)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "note"
        title: "Sticky Notes"
        subtitle: "Desktop note pads and scratchpad deck"
        active: MatusConfig.backgroundWidgets.notes.enabled
        onClicked: root.hubState.openSubPage(6)
    }

    HubNavRow {
        first: false
        last: true
        iconName: "timer"
        title: "Timers"
        subtitle: "Pomodoro timer and stopwatch widgets"
        active: MatusConfig.backgroundWidgets.timers.enabled
        onClicked: root.hubState.openSubPage(7)
    }

    // --- System & Media Section ---
    HubSectionHeader {
        first: false
        text: "System & Media"
    }

    HubNavRow {
        first: true
        last: false
        iconName: "memory"
        title: "System Resources"
        subtitle: "CPU, RAM, GPU, disk, and battery monitors"
        active: MatusConfig.backgroundWidgets.resources.enabled
        onClicked: root.hubState.openSubPage(8)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "play_circle"
        title: "Media Player"
        subtitle: "Desktop playback controls and album art card"
        active: MatusConfig.backgroundWidgets.media.enabled
        onClicked: root.hubState.openSubPage(9)
    }

    HubNavRow {
        first: false
        last: true
        iconName: "graphic_eq"
        title: "Audio Visualiser"
        subtitle: "Live audio spectrum waveform behind the desktop"
        active: MatusConfig.visualiser.enabled
        onClicked: root.hubState.openSubPage(10)
    }

    // --- Custom & Personal Section ---
    HubSectionHeader {
        first: false
        text: "Custom & Personal"
    }

    HubNavRow {
        first: true
        last: false
        iconName: "photo"
        title: "Images & Stickers"
        subtitle: "Photo stickers and pinned custom images"
        active: MatusConfig.backgroundWidgets.customImage.enabled || MatusConfig.backgroundWidgets.sticker.enabled
        onClicked: root.hubState.openSubPage(11)
    }

    HubNavRow {
        first: false
        last: false
        iconName: "title"
        title: "Custom Text"
        subtitle: "Free-form text with custom typography"
        active: MatusConfig.backgroundWidgets.customText.enabled
        onClicked: root.hubState.openSubPage(12)
    }

    HubNavRow {
        first: false
        last: true
        iconName: "badge"
        title: "User Card"
        subtitle: "Profile avatar and system identity card"
        active: MatusConfig.backgroundWidgets.usercard.enabled
        onClicked: root.hubState.openSubPage(13)
    }
}
