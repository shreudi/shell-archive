import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core

Item {
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: pillBg.implicitWidth
    implicitHeight: pillBg.implicitHeight

    Rectangle {
        id: pillBg

        anchors.fill: parent
        implicitWidth: row.implicitWidth + 16
        implicitHeight: row.implicitHeight + 6
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.outline, 0.3)
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Theming.spacingSm

        Repeater {
            model: 9

            Rectangle {
                id: wsDot

                required property int index
                property var ws: Hyprland.workspaces.values.find(w => w.id === wsDot.index + 1)
                property bool isActive: Hyprland.focusedWorkspace?.id === (wsDot.index + 1)

                width: 20
                height: 20
                radius: 16
                color: wsDot.isActive ? Theming.primary : Theming.surfaceContainerHigh

                Text {
                    anchors.centerIn: parent
                    text: wsDot.index + 1
                    color: wsDot.isActive ? Theming.primaryOn : Theming.outline
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSize
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: Hyprland.dispatch("workspace " + (wsDot.index + 1))
                }
            }
        }
    }
}
