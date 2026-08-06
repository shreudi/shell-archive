import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Hyprland event wiring for bar auto-hide: debounced workspace refresh on
// special-workspace changes, plus idle-inhibit passthrough. Extracted from
// BarContent.qml to keep the layout file focused on geometry and presentation.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null

    IdleInhibitor {
        window: root.shellPanel
        enabled: MatusIdleService.idleInhibited
    }

    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                specialWsDebounce.schedule();
        }

        target: Hyprland
        enabled: MatusConfig.barAutoHide === "smart"
    }

    MatusDebounce {
        id: specialWsDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    // Focus guard fallback: catches missed activespecial events.
    Timer {
        id: guardFallback

        interval: 50
        onTriggered: MatusOverlays.checkFocusGuard()
    }

    // Focus guard: listens for activespecial (fires after Hyprland's focus
    // restoration) and undoes special-workspace reopening on panel close.
    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2") {
                if (MatusOverlays.focusGuarding)
                    Qt.callLater(MatusOverlays.checkFocusGuard);
                else
                    specialWsDebounce.schedule();
            }
        }

        target: Hyprland
    }

    // Drives the fallback Timer when focusGuarding is armed.
    Connections {
        function onFocusGuardingChanged() {
            if (MatusOverlays.focusGuarding)
                guardFallback.start();
        }

        target: MatusOverlays
    }
}
