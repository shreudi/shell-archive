pragma Singleton

import QtQuick
import Quickshell.Hyprland

QtObject {
    id: root

    property int activePopups: 0
    property var barContent: null
    property var drawersContent: null

    // ponytail: composite readiness gate. Visible shell surfaces wait on this
    // before revealing, eliminating the default-config -> saved-config snap at
    // boot. Colors are valid from frame 1 (baked Theming defaults), so only
    // config + both content modules need to be ready.
    readonly property bool shellReady: MatusConfig.configLoaded && barContent !== null && drawersContent !== null

    // --- Special Workspace Reopen Guard ---
    // Hyprland re-shows the last special workspace when a layer surface unmaps
    // (or releases keyboard focus) while the active regular workspace is empty:
    // its focus restoration falls back to the last-remembered workspace. Armed
    // on overlay close; if the next activespecial event reports a shown special
    // workspace, we undo it with togglespecialworkspace (not a layer unmap, so
    // it doesn't cascade).
    property bool focusGuardArmed: false

    signal toggleControlCenter
    signal togglePowerMenu
    signal toggleNotifications
    signal toggleMediaPlayer
    signal togglePowerProfile
    signal toggleLauncher
    signal toggleWallpaperPicker
    signal toggleHub
    signal pickColor
    signal showTextOsd(string icon, string text)

    function isMonitorFullscreen(workspaces, monitorName) {
        return workspaces.some(function (workspace) {
            if (!workspace.active)
                return false;

            if (!workspace.monitor || workspace.monitor.name !== monitorName)
                return false;

            return workspace.toplevels.values.some(function (toplevel) {
                return toplevel.wayland && toplevel.wayland.fullscreen;
            });
        });
    }

    // --- Special Workspace Reopen Guard ---
    // Arm only when the active workspace has no toplevels — the sole case where
    // Hyprland's restore misfires. With-window closes restore correctly and are
    // left untouched, so this can't reintroduce the with-window regression.
    // The disarm Timer is hosted in BarContentEvents.qml (QtObject can't hold
    // child objects) and restarted whenever focusGuardArmed flips true.
    function armFocusGuard() {
        var ws = Hyprland.focusedWorkspace;
        var count = ws ? ws.toplevels.values.length : -1;
        MatusLogger.log("FGrd", "armFocusGuard called: wsId=" + (ws ? ws.id : "null") + " toplevels=" + count);
        if (!ws || count > 0)
            return;

        root.focusGuardArmed = true;
        MatusLogger.log("FGrd", "guard ARMED (empty workspace)");
    }

    // Undo an unwanted special-workspace reopen. One-shot: first shown event
    // after arming toggles it back off and disarms. Hyprland reports names with
    // a "special:" prefix but togglespecialworkspace wants the bare name.
    function undoSpecialReopen(specialWsName) {
        if (!root.focusGuardArmed)
            return;

        root.focusGuardArmed = false;
        var bare = specialWsName.startsWith("special:") ? specialWsName.substring(8) : specialWsName;
        MatusLogger.log("FGrd", "undoSpecialReopen: raw='" + specialWsName + "' bare='" + bare + "' → hl.dsp.workspace.toggle_special('" + bare + "')");
        Hyprland.dispatch("hl.dsp.workspace.toggle_special('" + bare + "')");
    }
}
