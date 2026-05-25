import "../ControlCenter"
import "../Notifications"
import "../PowerMenu"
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
    color: "transparent"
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

    Loader {
        id: powerMenuLoader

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
                _powerMenuInitTimer.start();
            }
        }

        Timer {
            id: _powerMenuInitTimer

            interval: 100
            onTriggered: {
                if (powerMenuLoader.item)
                    powerMenuLoader.item.toggle();

            }
        }

        sourceComponent: PowerMenu {
            barWindow: root
        }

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

    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)

        Item {
            anchors.fill: parent
            anchors.leftMargin: Theming.barPadding
            anchors.rightMargin: Theming.barPadding
            anchors.topMargin: Theming.barPadding
            anchors.bottomMargin: Theming.barPadding

            // Left Section
            RowLayout {
                id: leftSection

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacing

                PowerMenuToggle {
                    powerMenuLoader: powerMenuLoader
                }

                ThemeToggle {
                }

                IdleToggle {
                }

                SystemMonitor {
                }

            }

            // Middle Section
            RowLayout {
                id: middleSection

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacing

                Clock {
                }

                Workspaces {
                }

                Weather {
                }

            }

            // Right Section
            RowLayout {
                id: rightSection

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacing

                DateWidget {
                }

                ControlCenterToggle {
                    controlCenter: controlCenter
                }

                SettingsToggle {
                    settingsLoader: settingsLoader
                }

                NotificationToggle {
                    notificationPanel: notificationPanel
                }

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
        name: "notifications"
        description: "Toggle notification panel"
        onPressed: notificationPanel.toggle()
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

    GlobalShortcut {
        appid: "matushell"
        name: "powerMenu"
        description: "Toggle power menu"
        onPressed: powerMenuLoader.toggle()
    }

}
