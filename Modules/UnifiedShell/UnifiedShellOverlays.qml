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

    // notifications are not lazy loaded because they are needed to function like (toasts, etc.)
    Notifications {
        id: notifications

        barWindow: root.barWindow
    }

    LazyLoader {
        id: controlCenterLoader

        loading: true

        ControlCenter {
            barWindow: root.barWindow
            hubToggleFn: () => hubLoader.toggle()
        }
    }

    LazyLoader {
        id: notificationPanelLoader

        loading: true

        NotificationPanel {
            barWindow: root.barWindow
        }
    }

    LazyLoader {
        id: powerProfileLoader

        loading: true

        PowerProfile {
            barWindow: root.barWindow
        }
    }

    LazyLoader {
        id: mediaPlayerLoader

        loading: true

        MediaPlayer {
            barWindow: root.barWindow
        }
    }

    LazyLoader {
        id: systemTrayLoader

        loading: true

        SystemTray.SystemTrayPopup {}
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
            if (controlCenterLoader.active)
                controlCenterLoader.item.toggle();
        }

        function onTogglePowerMenu() {
            powerMenuLoader.toggle();
        }

        function onToggleNotifPanel() {
            if (notificationPanelLoader.active)
                notificationPanelLoader.item.toggle();
        }

        function onToggleMediaPlayer() {
            if (mediaPlayerLoader.active)
                mediaPlayerLoader.item.toggle();
        }

        function onTogglePowerProfile() {
            if (powerProfileLoader.active)
                powerProfileLoader.item.toggle();
        }

        function onToggleHub() {
            hubLoader.toggle();
        }

        function onToggleWallpaperPicker() {
            hubLoader.toggleAs("toggleWallpaperPicker");
        }

        function onToggleSystemTray(anchorWidget, trayItemData) {
            if (systemTrayLoader.active)
                systemTrayLoader.item.toggle(anchorWidget, trayItemData);
        }

        target: MatusOverlays
    }
}
