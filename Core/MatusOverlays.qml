pragma Singleton

import QtQuick
import Quickshell.Hyprland

// Cross-module coordination hub for the unified shell. Three concerns:
//   1. REGISTRY — content modules publish themselves here during construction
//      (Component.onCompleted); parents and siblings read the references back
//      (e.g. ReservationWindows reads barContent, ShellBackgrounds reads
//      activeOverlay to render the popout background).
//   2. TOGGLE SIGNALS — bar widgets and GlobalShortcuts emit; ShellOverlays /
//      DrawersContent consume. Emitters never hold overlay references.
//   3. HELPERS — fullscreen detection shared by BarContent and ReservationWindows.
QtObject {
    // --- Registry (written by content modules, read by shell hosts) ---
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

    // --- Toggle Signals (emitted by widgets + shortcuts, consumed by hosts) ---
    signal toggleSystemTray(var anchorWidget, var trayItemData)
    signal toggleMediaPlayer(var anchorWidget)
    signal toggleDashboard(var view, var anchorWidget)
    signal toggleActiveWindow(var anchorWidget)
    signal toggleControlCenter
    signal togglePowerMenu
    signal toggleNotifPanel
    signal togglePowerProfile(var anchorWidget)
    signal toggleSystemMonitor
    signal toggleLauncher
    signal toggleWallpaperPicker
    signal toggleHub
    signal toggleWidgetSettings
    signal pickColor
    signal snipRequested(int mode)
    signal recordRequested(int mode)
    signal recordFullscreenNow
    signal showTextOsd(string icon, string text)
    signal flushOverlays

    // --- Helpers ---
    function isMonitorFullscreen(monitor) {
        if (!monitor)
            return false;

        const sp = monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null;
        const visibleSpecialName = (sp && sp.name) ? sp.name : "";

        return Hyprland.workspaces.values.some(function (workspace) {
            if (!workspace.monitor || workspace.monitor.name !== monitor.name)
                return false;

            const isVisible = workspace.active || (visibleSpecialName !== "" && workspace.name === visibleSpecialName);
            if (!isVisible)
                return false;

            return workspace.toplevels.values.some(function (toplevel) {
                return (toplevel.wayland && toplevel.wayland.fullscreen) || (toplevel.lastIpcObject && toplevel.lastIpcObject.fullscreen > 0);
            });
        });
    }
}
