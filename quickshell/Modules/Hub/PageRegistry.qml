pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Page metadata for the Hub sidebar and window title.
// Index-correlated with PageCompRegistry.pageComps — keep both lists in sync.
Singleton {
    // Index of the user-account page. Reached via the sidebar user button,
    // hidden from the regular tab list via its userOnly flag.
    readonly property int userPageIdx: pages.length - 1

    readonly property list<var> pages: [
        {
            icon: "wallpaper",
            title: "Style & Theming",
            subtitle: "Wallpaper, appearance, colours",
            wip: false
        },
        {
            icon: "widgets",
            title: "Background Widgets",
            subtitle: "Desktop widgets",
            wip: false
        },
        {
            icon: "crop_16_9",
            title: "Status Bar",
            subtitle: "Bar, Widgets, Dynamic Island",
            wip: false
        },
        {
            icon: "bottom_drawer",
            title: "Dock & Launcher",
            subtitle: "Dock, launcher",
            wip: false
        },
        {
            icon: "lock",
            title: "Lockscreen",
            subtitle: "Lockscreen widgets, clock",
            wip: false
        },
        {
            icon: "wifi",
            title: "Network",
            subtitle: "Wi-Fi, ethernet, VPN",
            wip: true
        },
        {
            icon: "devices",
            title: "Connected Devices",
            subtitle: "Bluetooth, pairing",
            wip: true
        },
        {
            icon: "volume_up",
            title: "Audio",
            subtitle: "App volumes, devices",
            wip: true
        },
        {
            icon: "settings",
            title: "Services",
            subtitle: "System services",
            wip: false
        },
        {
            icon: "extension",
            title: "Plugins",
            subtitle: "Manage plugins",
            wip: true
        },
        {
            icon: "update",
            title: "Updates",
            subtitle: "System updates",
            wip: true
        },
        {
            icon: "desktop_windows",
            title: "Display",
            subtitle: "Monitors, resolution, scaling",
            wip: true
        },
        {
            icon: "devices_other",
            title: "System & Devices",
            subtitle: "Display, network, bluetooth, audio",
            wip: true
        },
        {
            icon: "person",
            title: "User Account",
            subtitle: "Profile picture, session info",
            userOnly: true
        }
    ]
}
