pragma ComponentBehavior: Bound

import QtQuick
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

    // control center is not lazy loaded because services are needed to function like (wifi, bluetooth, etc.)
    ControlCenter {
        id: controlCenter

        barWindow: root.barWindow
        hubToggleFn: () => hubLoader.toggle()
    }

    // notifications are not lazy loaded because they are needed to function like (toasts, etc.)
    Notifications {
        id: notifications

        barWindow: root.barWindow
    }

    MatusLazyLoader {
        id: notificationPanelLoader

        sourceComponent: NotificationPanel {
            barWindow: root.barWindow
        }
    }

    MatusLazyLoader {
        id: powerProfileLoader

        sourceComponent: PowerProfile {
            barWindow: root.barWindow
        }
    }

    MatusLazyLoader {
        id: mediaPlayerLoader

        sourceComponent: MediaPlayer {
            barWindow: root.barWindow
        }
    }

    MatusLazyLoader {
        id: powerMenuLoader

        // MatusCenteredOverlay maps on open() (no pre-existing grab to settle),
        // so skip the default 100ms _initTimer like Hub.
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

    MatusLazyLoader {
        id: hubLoader

        // FloatingWindow creates its surface on visible=true (no focus grab like
        // layer surfaces), so skip the default 100ms _initTimer settle for snappier
        // opens after destroy-on-close forces a full reload every time.
        initInterval: 0

        sourceComponent: Hub {
            barWindow: root.barWindow
        }

        // Destroy the Hub instance on close so the next open is a fresh FloatingWindow
        // at default dimensions — mirrors caelestia nexus (WindowFactory.qml), where a
        // destroyed surface can't accumulate user resize state. Both toggle entry points
        // (MatusOverlays.toggleHub, CC's hubToggleFn) route through this loader.
        Connections {
            function onCloseFinished() {
                hubLoader.active = false;
            }

            target: hubLoader.item
        }
    }

    MatusLazyLoader {
        id: systemTrayLoader

        sourceComponent: SystemTray.SystemTrayPopup {}
    }

    Connections {
        function onToggleControlCenter() {
            controlCenter.toggle();
        }

        function onTogglePowerMenu() {
            powerMenuLoader.toggle();
        }

        function onToggleNotifications() {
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
            if (!systemTrayLoader.active)
                systemTrayLoader.active = true;
            Qt.callLater(() => systemTrayLoader.item.toggle(anchorWidget, trayItemData));
        }

        target: MatusOverlays
    }
}
