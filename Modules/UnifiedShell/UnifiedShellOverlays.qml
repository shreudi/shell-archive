pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.ControlCenter
import qs.Modules.MediaPlayer
import qs.Modules.Notifications
import qs.Modules.PowerMenu
import qs.Modules.PowerProfile
import qs.Modules.Hub
import qs.Modules.SystemTray as SystemTray

Item {
    id: root

    required property var shellPanel
    required property var barWindow

    // notifications are preloaded because they are needed to function like (toasts, etc.)
    LazyLoader {
        loading: true // preload

        Notifications {
            id: notifications

            barWindow: root.barWindow
        }
    }

    MatusWarmLoader {
        id: controlCenterLoader

        sourceComponent: ControlCenter {
            barWindow: root.barWindow
            hubToggleFn: () => hubLoader.toggle()
        }
    }

    MatusWarmLoader {
        id: notificationPanelLoader

        sourceComponent: NotificationPanel {
            barWindow: root.barWindow
        }
    }

    MatusWarmLoader {
        id: powerProfileLoader

        sourceComponent: PowerProfile {
            barWindow: root.barWindow
        }
    }

    MatusWarmLoader {
        id: mediaPlayerLoader

        sourceComponent: MediaPlayer {
            barWindow: root.barWindow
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

        sourceComponent: SystemTray.SystemTrayPopup {
            barWindow: root.barWindow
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
    }

    MatusDestroyableLoader {
        id: powerMenuLoader

        sourceComponent: PowerMenu {
            barWindow: root.barWindow
        }
    }

    MatusDestroyableLoader {
        id: hubLoader

        sourceComponent: Hub {
            barWindow: root.barWindow
        }
    }

    // To toggle overlays
    Connections {
        function onToggleControlCenter() {
            controlCenterLoader.toggle();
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

    // To flush warm loaders
    Connections {
        function onSleepRequested() {
            controlCenterLoader.flush();
            notificationPanelLoader.flush();
            mediaPlayerLoader.flush();
            powerProfileLoader.flush();
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                controlCenterLoader.flush();
                notificationPanelLoader.flush();
                mediaPlayerLoader.flush();
                powerProfileLoader.flush();
            }
        }

        target: MatusIdleService
    }
}
