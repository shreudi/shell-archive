pragma Singleton

import QtQuick

QtObject {
    property int activePopups: 0
    property var barContent: null
    property var drawersContent: null
    property var systemTrayPopup: null
    property var activeOverlay: null

    // ponytail: composite readiness gate. Visible shell surfaces wait on this
    // before revealing, eliminating the default-config -> saved-config snap at
    // boot. Colors are valid from frame 1 (baked Theming defaults), so only
    // config + both content modules need to be ready.
    readonly property bool shellReady: MatusConfig.configLoaded && barContent !== null && drawersContent !== null

    signal toggleControlCenter
    signal togglePowerMenu
    signal toggleSystemTray(var anchorWidget, var trayItemData)
    signal toggleNotifPanel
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
}
