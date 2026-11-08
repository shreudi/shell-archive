pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Local State ---
    readonly property bool isVertical: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"

    title: "Dashboard"
    isSubPage: true

    // Navigation
    HubSectionHeader {
        first: true
        text: "Navigation"
    }

    MatusToggleRow {
        first: true
        last: true
        iconName: "segment"
        title: "Show navigation rail"
        subtitle: MatusConfig.bar.dashboard.showNav ? "Dashboard popout shows the 8-view rail" : "Hidden; reach views from the Home cards"
        checked: MatusConfig.bar.dashboard.showNav
        active: MatusConfig.bar.dashboard.showNav
        onToggled: {
            MatusConfig.bar.dashboard.showNav = !MatusConfig.bar.dashboard.showNav
            MatusLogger.log("Set", "Dashboard showNav: " + MatusConfig.bar.dashboard.showNav)
        }
    }

    // Appearance (vertical Dashboard popup only; horizontal follows global popout mode)
    HubSectionHeader {
        visible: root.isVertical
        first: false
        text: "Appearance"
    }

    MatusConnectedRow {
        visible: root.isVertical
        first: true
        last: true
        interactive: false
        iconName: "page_header"
        title: "Dashboard style"
        active: true
        subtitle: MatusConfig.bar.dashboard.mode === "connected" ? "Connected to the top screen edge" : "Floating top-edge panel"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Float", "Connected"]
                currentIndex: MatusConfig.bar.dashboard.mode === "connected" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 1 ? "connected" : "float"
                    MatusConfig.bar.dashboard.mode = mode
                    MatusLogger.log("Set", "Dashboard mode: " + mode)
                }
            }
        ]
    }
}
