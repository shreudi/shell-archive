pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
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

        initInterval: 0

        sourceComponent: ControlCenter {
            barWindow: root.barWindow
            hubToggleFn: () => hubLoader.toggle()
        }

        Connections {
            function onCloseFinished() {
                controlCenterLoader.active = false;
            }

            target: controlCenterLoader.item
        }
    }

    MatusDestroyableLoader {
        id: notificationPanelLoader

        initInterval: 0

        sourceComponent: NotificationPanel {
            barWindow: root.barWindow
        }

        Connections {
            function onCloseFinished() {
                notificationPanelLoader.active = false;
            }

            target: notificationPanelLoader.item
        }
    }

    MatusDestroyableLoader {
        id: powerProfileLoader

        initInterval: 0

        sourceComponent: PowerProfile {
            barWindow: root.barWindow
        }

        Connections {
            function onCloseFinished() {
                powerProfileLoader.active = false;
            }

            target: powerProfileLoader.item
        }
    }

    MatusDestroyableLoader {
        id: mediaPlayerLoader

        initInterval: 0

        sourceComponent: MediaPlayer {
            barWindow: root.barWindow
        }

        Connections {
            function onCloseFinished() {
                mediaPlayerLoader.active = false;
            }

            target: mediaPlayerLoader.item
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

        initInterval: 0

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

        Connections {
            function onCloseFinished() {
                systemTrayLoader.active = false;
            }

            target: systemTrayLoader.item
        }
    }

    MatusDestroyableLoader {
        id: powerMenuLoader

        initInterval: 0

        sourceComponent: PowerMenu {
            barWindow: root.barWindow
        }

        // Destroy on clean close so next open is a fresh instance. Skipped when
        // PowerMenu has a pending action (suspend/hibernate delay timer) — the
        // instance stays alive until that completes, then a later clean close destroys.
        Connections {
            function onCloseFinished() {
                powerMenuLoader.active = false;
            }

            target: powerMenuLoader.item
        }
    }

    MatusDestroyableLoader {
        id: hubLoader

        initInterval: 0

        sourceComponent: Hub {
            barWindow: root.barWindow
        }

        // Destroy the Hub instance on close so the next open is a fresh FloatingWindow
        Connections {
            function onCloseFinished() {
                hubLoader.active = false;
            }

            target: hubLoader.item
        }
    }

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
}
