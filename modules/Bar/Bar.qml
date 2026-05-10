import "../ControlCenter"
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
                active: controlCenter.isOpen
                onClicked: controlCenter.toggle()
            }

        }

    }

}
