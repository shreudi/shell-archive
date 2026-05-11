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

    ControlCenter {
        id: controlCenter

        barWindow: root
        settingsRef: settingsPanel
    }

    Settings {
        id: settingsPanel

        barWindow: root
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
                controlCenter: controlCenter
            }

            MatusIconButton {
                iconName: "settings"
                buttonSize: 26
                iconSize: 14
                onClicked: settingsPanel.toggle()
            }

        }

    }

    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: settingsPanel.toggle()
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

}
