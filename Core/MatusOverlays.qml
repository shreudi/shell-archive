pragma Singleton

import QtQuick

QtObject {
    property int activePopups: 0

    signal toggleControlCenter()
    signal toggleSettings()
    signal togglePowerMenu()
    signal toggleNotifications()
    signal toggleMediaPlayer()
    signal togglePowerProfile()
    signal pickColor()
    signal showTextOsd(string icon, string text)

    function isMonitorFullscreen(workspaces, monitorName) {
        return workspaces.some(function(workspace) {
            if (!workspace.active) return false;
            if (!workspace.monitor || workspace.monitor.name !== monitorName) return false;
            return workspace.toplevels.values.some(function(toplevel) {
                return toplevel.wayland && toplevel.wayland.fullscreen;
            });
        });
    }
}
