import "../ControlCenter"
import "../../Core"
import "Widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core

PanelWindow {
    id: root

    property bool debugEnabled: true

    color: Theming.surface
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Theming.barHeight + Theming.barPadding

    ControlCenter {
        id: controlCenter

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

            MatusIconButton {
                iconName: Theming.currentTheme === "dark" ? "light_mode" : "dark_mode"
                buttonSize: 26
                iconSize: 14
                onClicked: Theming.toggleTheme()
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

        }

        RowLayout {
            id: rightSection

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            Systemvitals {
            }

            MatusIconButton {
                iconName: "settings"
                active: controlCenter.isOpen
                buttonSize: 26
                iconSize: 14
                onClicked: controlCenter.toggle()
            }

        }

    }

}
