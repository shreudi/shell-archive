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

    // Special-workspace reopen guard: undoes Hyprland's bad restore after an
    // overlay closes on an empty workspace. activespecial data is "<wsName>,<mon>"
    // when a special workspace is shown, or ",<mon>" when hidden — only a non-empty
    // name (a shown event) while armed triggers the undo.
    Connections {
        function onRawEvent(event) {
            if (event.name !== "activespecial" && event.name !== "activespecialv2")
                return;

            if (MatusOverlays.focusGuardArmed) {
                var comma = event.data.indexOf(",");
                var wsName = comma >= 0 ? event.data.substring(0, comma) : event.data;
                MatusLogger.log("FGrd", "activespecial while ARMED: data='" + event.data + "' parsed='" + wsName + "'");
                if (wsName.length > 0)
                    MatusOverlays.undoSpecialReopen(wsName);
            }
        }

        target: Hyprland
    }

    // Disarms the guard after the window so a later legitimate special-workspace
    // open isn't wrongly undone. Restarted each time focusGuardArmed flips true.
    Timer {
        id: guardDisarmTimer

        interval: 250
        onTriggered: MatusOverlays.focusGuardArmed = false
    }

    Connections {
        function onFocusGuardArmedChanged() {
            if (MatusOverlays.focusGuardArmed)
                guardDisarmTimer.restart();
        }

        target: MatusOverlays
    }
}
