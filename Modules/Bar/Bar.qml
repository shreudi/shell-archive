import "../ControlCenter"
import "../Notifications"
import "../Settings"
import "Widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Components
import qs.Core
import qs.Services

PanelWindow {
    // Reference MatusIdleService to ensure it starts at startup

    id: root

    property bool debugEnabled: true

    WlrLayershell.namespace: "matushell:bar"
    color: Theming.surface
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Theming.barHeight + Theming.barPadding

    // Directly instantiated (not lazy-loaded): the services it depends on
    // (Network, Bluetooth, Display brightness) need to be initialised at
    // startup so they're ready before the user interacts with them.
    ControlCenter {
        id: controlCenter

        barWindow: root
        settingsToggleFn: () => {
            return settingsLoader.toggle();
        }
    }

    NotificationPopups {
        id: notifications

        barWindow: root
    }

    NotificationPanel {
        id: notificationPanel

        barWindow: root
    }

    // Lazy-loaded: Settings is rarely opened, so deferring its creation
    // (and its child services) saves startup time. The _pendingToggle +
    // Timer pattern handles the async Loader lifecycle — the toggle is
    // queued on first request and fired once the component is fully incubated.
    Loader {
        id: settingsLoader

        property bool _pendingToggle: false

        function toggle() {
            if (!active) {
                _pendingToggle = true;
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingToggle) {
                _pendingToggle = false;
                _settingsInitTimer.start();
            }
        }

        Timer {
            id: _settingsInitTimer

            interval: 100
            onTriggered: {
                if (settingsLoader.item)
                    settingsLoader.item.toggle();

            }
        }

        sourceComponent: Settings {
            barWindow: root
        }

    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Theming.barPadding
        anchors.rightMargin: Theming.barPadding
        anchors.topMargin: Theming.barPadding
        anchors.bottomMargin: Theming.barPadding

        RowLayout {
            id: leftSection

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            Workspaces {
            }

            ThemeToggle {
            }

            IdleToggle {
            }

        }

        RowLayout {
            id: middleSection

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            Clock {
            }

            Date {
            }

            Weather {
            }

        }

        RowLayout {
            id: rightSection

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            SystemMonitor {
            }

            NotificationToggle {
                notificationList: notificationPanel
            }

            ControlCenterToggle {
                controlCenter: controlCenter
            }

            MatusIconButton {
                iconName: "settings"
                // Slightly smaller than standard iconCircleSize to fit the bar
                buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
                iconSize: Theming.fontSize
                onClicked: settingsLoader.toggle()
            }

        }

    }

    IdleInhibitor {
        window: root
        enabled: MatusIdleService.idleInhibited
    }

    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: settingsLoader.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: controlCenter.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "themeToggle"
        description: "Toggle light/dark theme"
        onPressed: Theming.toggleTheme()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "toggleDnd"
        description: "Toggle Do Not Disturb"
        onPressed: MatusNotificationService.toggleDnd()
    }

}
