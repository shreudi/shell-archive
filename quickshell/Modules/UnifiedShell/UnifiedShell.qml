pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Unified shell entry: one full-screen ShellWindow per monitor hosting the bar,
// drawers, popouts, and all shell backgrounds on a single matushell:shell
// surface.
Item {
    id: root

    // bar is single instance so only appear on primary screen
    readonly property var barScreen: Quickshell.screens[0]

    Variants {
        model: Quickshell.screens

        // Each screen gets its own ShellWindow instance, which is the unified shell panel window
        ShellWindow {
            required property var modelData

            screen: modelData
            shellScreen: modelData
            barScreen: root.barScreen
        }
    }
}
