pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Unified shell entry: one full-screen ShellWindow per monitor hosting the bar,
// drawers, overlays, and all shell backgrounds on a single matushell:shell
// surface. Caelestia-equivalent: Drawers.qml.
Item {
    id: root

    // The bar is a single instance (mirrors the old standalone Bar PanelWindow which
    // defaulted to the primary screen). Lockscreen.qml also relies on screens[0].
    readonly property var barScreen: Quickshell.screens[0]

    Variants {
        model: Quickshell.screens

        ShellWindow {
            required property var modelData

            screen: modelData
            shellScreen: modelData
            barScreen: root.barScreen
        }
    }
}
