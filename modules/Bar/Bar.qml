import QtQuick
import QtQuick.Layouts
import Quickshell
import "Widgets"
import "../ControlCenter"
import qs.Core

PanelWindow {
    id: root

    color: Theming.surface
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Theming.barHeight + Theming.barPadding

    property bool controlCenterOpen: false

    ControlCenter {
        id: controlCenter
        anchor.window: root
        anchor.rect.x: root.width - width - Theming.barPadding
        anchor.rect.y: root.height + Theming.barPadding
        visible: root.controlCenterOpen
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

            ControlCenterButton {
                active: root.controlCenterOpen
                onClicked: root.controlCenterOpen = !root.controlCenterOpen
            }

        }

    }

}
