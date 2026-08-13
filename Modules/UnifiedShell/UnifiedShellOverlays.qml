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

    LazyLoader {
        id: controlCenterLoader

        loading: true

        ControlCenter {
            barWindow: root.barWindow
            hubToggleFn: () => hubLoader.toggle()
        }
    }

    // notifications are not lazy loaded because they are needed to function like (toasts, etc.)
    Notifications {
        id: notifications

        barWindow: root.barWindow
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

    MatusDestroyableLoader {
        id: powerMenuLoader

        // MatusCenteredOverlay maps on open() (no pre-existing grab to settle),
        // so skip the default 100ms initTimer like Hub.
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

        // FloatingWindow creates its surface on visible=true (no focus grab like
        // layer surfaces), so skip the default 100ms initTimer settle for snappier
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

    LazyLoader {
        id: systemTrayLoader

        loading: true

        SystemTray.SystemTrayPopup {}
    }

    Connections {
        function onToggleControlCenter() {
            if (controlCenterLoader.active)
                controlCenterLoader.item.toggle();
        }

        function onTogglePowerMenu() {
            powerMenuLoader.toggle();
        }

        function onToggleNotifications() {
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
