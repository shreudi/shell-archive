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

    MatusDestroyableLoader {
        id: controlCenterLoader

        anchors.fill: parent
        retainOnClose: true
        asynchronous: true

        sourceComponent: ControlCenter {
            barWindow: root.barWindow
            hubToggleFn: () => hubLoader.toggle()
        }
    }

    MatusDestroyableLoader {
        id: notificationPanelLoader

        anchors.fill: parent
        retainOnClose: true

        sourceComponent: NotificationPanel {
            barWindow: root.barWindow
        }
    }

    MatusDestroyableLoader {
        id: powerProfileLoader

        anchors.fill: parent
        retainOnClose: true

        sourceComponent: PowerProfile {
            barWindow: root.barWindow
        }
    }

    MatusDestroyableLoader {
        id: mediaPlayerLoader

        anchors.fill: parent
        retainOnClose: true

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
            barWindow: root.barWindow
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
