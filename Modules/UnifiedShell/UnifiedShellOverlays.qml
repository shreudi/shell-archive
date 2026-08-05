pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Overlays
import qs.Modules.ControlCenter
import qs.Modules.MediaPlayer
import qs.Modules.Notifications
import qs.Modules.PowerMenu
import qs.Modules.PowerProfile
import qs.Modules.Settings
import qs.Modules.Hub

Item {
    id: root

    required property var shellPanel
    required property var barWindow

    // control center is not lazy loaded because services are needed to function like (wifi, bluetooth, etc.)
    ControlCenter {
        id: controlCenter

        barWindow: root.barWindow
        settingsToggleFn: () => settingsLoader.toggle()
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

        sourceComponent: PowerMenu {
            barWindow: root.barWindow
        }
    }

    MatusLazyLoader {
        id: settingsLoader

        sourceComponent: Settings {
            barWindow: root.barWindow
        }
    }

    MatusLazyLoader {
        id: hubLoader

        sourceComponent: Hub {
            barWindow: root.barWindow
        }
    }

    Connections {
        function onToggleControlCenter() {
            controlCenter.toggle();
        }

        function onToggleSettings() {
            settingsLoader.toggle();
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
            if (!hubLoader.active) {
                hubLoader.active = true;
                wpPendingTimer.start();
            } else if (hubLoader.item) {
                hubLoader.item.toggleWallpaperPicker();
            }
        }

        target: MatusOverlays
    }

    Timer {
        id: wpPendingTimer

        interval: 100
        onTriggered: if (hubLoader.item) hubLoader.item.toggleWallpaperPicker()
    }
}
