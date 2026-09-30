pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar.Widgets as BarWidgets

// Transient workspace flash for the Dynamic Island (ii-p3drovfx pattern):
// edge-detects focused-workspace switches and shows the user's configured
// workspace pager (material / gnome style) for a short TTL, then hands the
// island back to its rest modes. Independent of bar-section Workspaces
// widgets — both can coexist; this one only appears mid-switch.
Item {
    id: root

    // --- Public API ---
    // True while the pager is on screen (fade included) — the island sizes its
    // compact width to it and hides the rest pill while it lasts
    readonly property bool active: opacity > 0.01
    // Expanded dashboard / polkit auth own the island face — suppress the flash
    property bool suppressed: false
    readonly property real sidePadding: Math.round(16 * Theming.paddingMultiplier)

    // --- Local State ---
    // Switch edge detection: Hyprland only exposes state, so a switch is
    // derived from the previous vs current focused workspace id. previousWsId
    // must be plain seeded state — binding it to the current value would
    // compare the value against itself and never fire.
    property int previousWsId: -1
    readonly property int currentWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
    readonly property string currentWsName: Hyprland.focusedWorkspace ? (Hyprland.focusedWorkspace.name ?? "") : ""
    // Announce visibility — set by the edge detector, cleared by the TTL
    property bool announcing: false

    // --- Functions ---
    function announce() {
        root.announcing = true;
        hideTimer.restart();
        MatusLogger.log("Island", "Workspace switch → " + root.currentWsName);
    }

    // --- Layout & Geometry ---
    implicitWidth: ws.implicitWidth + root.sidePadding * 2
    implicitHeight: ws.implicitHeight
    width: implicitWidth
    height: implicitHeight
    opacity: (root.announcing && !root.suppressed) ? 1 : 0
    visible: opacity > 0.01

    onCurrentWsIdChanged: {
        const from = root.previousWsId;
        root.previousWsId = root.currentWsId;
        // Ignore startup seeding (either id -1) and same-id noise
        if (from === -1 || root.currentWsId === -1 || from === root.currentWsId)
            return;
        // Scratchpad / special workspace focus is noise, never a "switch"
        if (root.currentWsName.startsWith("special"))
            return;
        root.announce();
    }

    Component.onCompleted: root.previousWsId = root.currentWsId

    // The user's configured workspace pager, reused as-is
    BarWidgets.Workspaces {
        id: ws

        x: root.sidePadding
    }

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    // TTL: the pager fades back out and the rest modes return
    Timer {
        id: hideTimer

        interval: 2000
        onTriggered: root.announcing = false
    }
}
