pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Bar.Modal.PowerMenu
import qs.Modules.Bar.Popout.ControlCenter
import qs.Modules.Bar.Popout.MediaPlayer
import qs.Modules.Bar.Popout.Notifications
import qs.Modules.Bar.Popout.PowerProfile
import qs.Modules.Bar.Popout.SystemTray as SystemTray

// Host for every bar widget panels and overlays
// Also provide toggle signal for them
Item {
    id: root

    required property var bar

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

    // Control center is preloaded because it's slow to load.
    LazyLoader {
        id: controlCenterLoader

        loading: true

        ControlCenter {
            id: controlCenter

            parent: root
            bar: root.bar
            hubToggleFn: () => hubLoader.toggle()
        }
    }

    // These retain itself on close in ram, so can be toggled quickly as its often used.
    MatusDestroyableLoader {
        id: notificationPanelLoader

        anchors.fill: parent
        retainOnClose: true

        sourceComponent: NotificationPanel {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: powerProfileLoader

        anchors.fill: parent
        retainOnClose: true

        sourceComponent: PowerProfile {
            bar: root.bar
        }
    }

    MatusDestroyableLoader {
        id: mediaPlayerLoader

        anchors.fill: parent
        retainOnClose: true

        sourceComponent: MediaPlayer {
            bar: root.bar
        }
    }

    // These destroy on close to save memory, so they are loaded on demand.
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

        sourceComponent: Hub {
            bar: root.bar
        }
    }

    // To toggle overlays
    Connections {
        // LazyLoader.item force-completes async incubation on access,
        // so this is only null before boot reload finishes no pending queue needed.
        function onToggleControlCenter() {
            if (controlCenterLoader.item)
                controlCenterLoader.item.toggle();
        }

        function onTogglePowerMenu() {
            powerMenuLoader.toggle();
        }

        function onToggleNotifPanel() {
            notificationPanelLoader.toggle();
        }

        function onToggleMediaPlayer() {
            mediaPlayerLoader.toggle();
        }

        function onTogglePowerProfile() {
            powerProfileLoader.toggle();
        }

        function onToggleHub() {
            hubLoader.toggle();
        }

        function onToggleWallpaperPicker() {
            hubLoader.toggleAs("toggleWallpaperPicker");
        }

        function onToggleSystemTray(anchorWidget, trayItemData) {
            systemTrayLoader.toggleWithArgs(anchorWidget, trayItemData);
        }

        target: MatusOverlays
    }

    // To flush warm loaders when going sleep or screen is off
    Connections {
        function onSleepRequested() {
            notificationPanelLoader.flush();
            mediaPlayerLoader.flush();
            powerProfileLoader.flush();
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                notificationPanelLoader.flush();
                mediaPlayerLoader.flush();
                powerProfileLoader.flush();
            }
        }

        target: MatusIdleService
    }
}
