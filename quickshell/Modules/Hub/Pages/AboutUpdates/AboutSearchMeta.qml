pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    id: root

    // Search metadata for the System, Plugins, About chapter — colocated with the pages it describes.
    readonly property var entries: [
        {
            chapterIdx: 6,
            subPageIdx: 0,
            section: "SYSTEM & DEVICES",
            title: "Display & monitors",
            subtitle: "Monitors, resolution, refresh rates, and scaling",
            keywords: "display monitor screen resolution refresh hz scaling mirror arrange",
            controlType: "nav",
            iconName: "desktop_windows"
        },
        {
            chapterIdx: 6,
            subPageIdx: 1,
            section: "SYSTEM & DEVICES",
            title: "Network & Wi-Fi",
            subtitle: "Wi-Fi, ethernet, and VPN connections",
            keywords: "network wifi ethernet vpn internet connection wireless",
            controlType: "nav",
            iconName: "wifi"
        },
        {
            chapterIdx: 6,
            subPageIdx: 2,
            section: "SYSTEM & DEVICES",
            title: "Connected devices",
            subtitle: "Bluetooth devices and pairing",
            keywords: "bluetooth devices pairing wireless headphones mouse keyboard",
            controlType: "nav",
            iconName: "devices"
        },
        {
            chapterIdx: 6,
            subPageIdx: 3,
            section: "SYSTEM & DEVICES",
            title: "Audio & sound",
            subtitle: "App volume mixer and sound devices",
            keywords: "audio volume sound mixer sink microphone speaker output input",
            controlType: "nav",
            iconName: "volume_up"
        },
        {
            chapterIdx: 7,
            subPageIdx: 0,
            section: "PLUGINS",
            title: "Plugins",
            subtitle: "Manage shell plugins and extensions",
            keywords: "plugins extensions addons manage install",
            controlType: "nav",
            iconName: "extension"
        },
        {
            chapterIdx: 8,
            subPageIdx: 0,
            section: "ABOUT",
            title: "System updates",
            subtitle: "Check for system and shell updates",
            keywords: "update upgrade packages system software",
            controlType: "nav",
            iconName: "update"
        },
        {
            chapterIdx: 8,
            subPageIdx: 1,
            section: "ABOUT",
            title: "User account",
            subtitle: "Profile, avatar, and session info",
            keywords: "user account profile avatar session username host uptime",
            controlType: "nav",
            iconName: "person"
        }
    ]
}
