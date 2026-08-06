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

    // --- Special Workspace Focus Guard ---
    // Hyprland's focus restoration after layer surface destruction can reopen
    // a hidden special workspace. The guard listens for the activespecial IPC
    // event (which fires AFTER Hyprland has done focus restoration) and undoes
    // the reopening by refocusing the workspace that was active before the panel.
    property bool focusGuarding: false
    property var focusGuardWs: null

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

    // --- Special Workspace Focus Guard ---
    function captureWorkspace() {
        return Hyprland.focusedWorkspace ? { id: Hyprland.focusedWorkspace.id, name: Hyprland.focusedWorkspace.name } : null;
    }

    function startFocusGuard(ws) {
        focusGuardWs = ws;
        focusGuarding = true;
    }

    function checkFocusGuard() {
        if (!focusGuarding)
            return;

        focusGuarding = false;
        var ws = Hyprland.focusedWorkspace;
        if (ws && ws.id < 0 && focusGuardWs && focusGuardWs.id > 0)
            Hyprland.dispatch("workspace " + focusGuardWs.name);
    }
}
