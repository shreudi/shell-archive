import "../ControlCenter"
import "../Settings"
import "Widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Components
import qs.Core

PanelWindow {
    id: root

    property bool debugEnabled: true

    WlrLayershell.namespace: "matushell:bar"
    color: Theming.surface
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Theming.barHeight + Theming.barPadding

    Loader {
        id: controlCenterLoader

        active: false
        sourceComponent: ControlCenter {
            barWindow: root
            settingsRef: settingsLoader.item
        }

        function ensureLoaded() {
            if (!active)
                active = true;
        }
    }

    Loader {
        id: settingsLoader

        active: false
        sourceComponent: Settings {
            barWindow: root
        }

        function ensureLoaded() {
            if (!active)
                active = true;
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

            ControlCenterToggle {
                controlCenter: controlCenterLoader.item
            }

            MatusIconButton {
                iconName: "settings"
                buttonSize: 26
                iconSize: 14
                onClicked: {
                    settingsLoader.ensureLoaded();
                    settingsLoader.item.toggle();
                }
            }

        }

    }

    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: {
            settingsLoader.ensureLoaded();
            settingsLoader.item.toggle();
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: {
            controlCenterLoader.ensureLoaded();
            controlCenterLoader.item.toggle();
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "themeToggle"
        description: "Toggle light/dark theme"
        onPressed: Theming.toggleTheme()
    }

}
