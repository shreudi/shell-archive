import QtQuick
import Quickshell.Hyprland
import qs.Core

// Hyprland event wiring for smart bar auto-hide: debounced workspace refresh
// on special-workspace changes. Extracted from BarContent.qml to keep the
// layout file focused on geometry and presentation.
Item {
    id: root

    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                specialWsDebounce.schedule();
        }

        target: Hyprland
        enabled: MatusConfig.bar.autoHide === "smart"
    }

    MatusDebounce {
        id: specialWsDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }
}
