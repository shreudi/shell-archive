pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Bar.Modal.PowerMenu
import qs.Modules.Bar.Popout.ActiveWindow
import qs.Modules.Bar.Popout.ControlCenter
import qs.Modules.Bar.Popout.Dashboard
import qs.Modules.Bar.Popout.MediaPlayer
import qs.Modules.Bar.Popout.Notifications
import qs.Modules.Bar.Popout.PowerProfile
import qs.Modules.Bar.Popout.SystemMonitor
import qs.Modules.Bar.Popout.SystemTray as SystemTray

// Host for every bar widget panels and overlays
// Also provide toggle signal for them
Item {
    id: root

    required property var bar

    function flushWarmLoaders() {
        controlCenterLoader.flush();
        notificationPanelLoader.flush();
        mediaPlayerLoader.flush();
        dashboardLoader.flush();
        powerProfileLoader.flush();
    }

    // Fill the parent so descendants using anchors.fill propagate the screen-sized geometry.
    // Without this, the click-outside scrim in BarPopout collapses to 0×0 and
    // clicks outside an open popup are swallowed by the shell surface instead of triggering closeRequested.
    anchors.fill: parent

    // Notification preloaded to catch incoming events on boot.
    LazyLoader {
        loading: true

        Notifications {
            id: notifications

            bar: root.bar
        }
    }

    // These retain itself on close in ram, so can be toggled quickly as its often used.
    MatusDestroyableLoader {
        id: controlCenterLoader

        anchors.fill: parent
        retainOnClose: true
        asynchronous: true

        sourceComponent: ControlCenter {
            bar: root.bar
            hubToggleFn: () => hubLoader.toggle()
            // Destroy-on-close loader, so active tracks the Hub's open state.
            settingsOpen: hubLoader.active
        }
    }

    MatusDestroyableLoader {
        id: notificationPanelLoader

        anchors.fill: parent
        retainOnClose: true
        asynchronous: true

        sourceComponent: NotificationPanel {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: powerProfileLoader

        anchors.fill: parent
        retainOnClose: true
        asynchronous: true

        sourceComponent: PowerProfile {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: mediaPlayerLoader

        anchors.fill: parent
        retainOnClose: true
        asynchronous: true

        sourceComponent: MediaPlayer {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: dashboardLoader

        anchors.fill: parent
        retainOnClose: true
        asynchronous: true

        sourceComponent: Dashboard {
            bar: root.bar
        }
    }

    // These destroy on close to save memory, so they are loaded on demand.
    MatusDestroyableLoader {
        id: systemMonitorLoader

        anchors.fill: parent
        asynchronous: true

        sourceComponent: SystemMonitor {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: activeWindowLoader

        anchors.fill: parent
        asynchronous: true

        sourceComponent: ActiveWindow {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: systemTrayLoader

        // Store args so they can be forwarded once the component finishes loading.
        property var pendingWidget: null
        property var pendingData: null

        function toggleWithArgs(widget, data) {
            if (!active) {
                pendingWidget = widget;
                pendingData = data;
                active = true;
            } else if (item) {
                item.toggle(widget, data);
            }
        }

        onLoaded: {
            if (pendingWidget !== null) {
                Qt.callLater(() => {
                    if (item) {
                        item.toggle(pendingWidget, pendingData);
                    }
                    pendingWidget = null;
                    pendingData = null;
                });
            }
        }

        anchors.fill: parent

        sourceComponent: SystemTray.SystemTrayPopup {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: powerMenuLoader

        sourceComponent: PowerMenu {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: hubLoader

        asynchronous: true

        sourceComponent: Hub {}
    }

    // To toggle overlays
    Connections {
        function onToggleControlCenter() {
            controlCenterLoader.toggle();
        }

        function onTogglePowerMenu() {
            // The island bar draws the session grid itself (DynamicIsland);
            // the centered modal serves non-island bar styles, or island with
            // the power add-on opted out.
            if (root.bar && root.bar.isIsland && MatusConfig.bar.island.power)
                return;
            powerMenuLoader.toggle();
        }

        function onToggleNotifPanel() {
            notificationPanelLoader.toggle();
        }

        function onToggleMediaPlayer(anchorWidget) {
            if (anchorWidget)
                mediaPlayerLoader.toggleAs("toggleWithAnchor", [anchorWidget]);
            else
                mediaPlayerLoader.toggle();
        }

        function onToggleDashboard(view, anchorWidget) {
            if (root.bar && root.bar.isIsland)
                return;

            dashboardLoader.toggleAs("toggleWithView", [view || "home", anchorWidget || null]);
        }

        function onTogglePowerProfile(anchorWidget) {
            if (anchorWidget)
                powerProfileLoader.toggleAs("toggleWithAnchor", [anchorWidget]);
            else
                powerProfileLoader.toggle();
        }

        function onToggleSystemMonitor() {
            systemMonitorLoader.toggle();
        }

        function onToggleActiveWindow(anchorWidget) {
            activeWindowLoader.toggleAs("toggleWithAnchor", [anchorWidget || null]);
        }

        function onToggleHub() {
            hubLoader.toggle();
        }

        function onToggleWallpaperPicker() {
            hubLoader.toggleAs("toggleWallpaperPicker");
        }

        function onToggleWidgetSettings() {
            hubLoader.toggleAs("toggleWidgetSettings");
        }

        function onToggleSystemTray(anchorWidget, trayItemData) {
            systemTrayLoader.toggleWithArgs(anchorWidget, trayItemData);
        }

        function onFlushOverlays() {
            root.flushWarmLoaders();
            gc();
        }

        target: MatusOverlays
    }

    // To flush warm loaders when going sleep, locking, or when screen is off
    Connections {
        function onSleepRequested() {
            root.flushWarmLoaders();
            gc();
        }

        function onLockRequested() {
            root.flushWarmLoaders();
            gc();
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                root.flushWarmLoaders();
                gc();
            }
        }

        target: MatusIdleService
    }

    // Flush warm loaders and close any open popouts when bar position changes at runtime
    Connections {
        function onPositionChanged() {
            if (MatusOverlays.activeOverlay)
                MatusOverlays.activeOverlay.close();
            root.flushWarmLoaders();
        }

        target: MatusConfig.bar
    }
}
