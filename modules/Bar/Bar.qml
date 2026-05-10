import QtQuick
import QtQuick.Layouts
import Quickshell
import "Widgets"
import qs.Core

PanelWindow {
    id: root

    color: Theming.surface
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Theming.barHeight + Theming.barPadding

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.barPadding
        anchors.rightMargin: Theming.barPadding
        anchors.topMargin: Theming.barPadding
        anchors.bottomMargin: Theming.barPadding
        spacing: Theming.spacing

        Workspaces {
        }

        Item {
            Layout.fillWidth: true
        }

        Clock {
        }

        Item {
            Layout.fillWidth: true
        }

        Systemvitals {
        }

    }

}
