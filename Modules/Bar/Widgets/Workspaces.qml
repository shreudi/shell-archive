import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core

Item {
    readonly property var visibleWorkspaces: {
        const allWs = Hyprland.workspaces?.values || []
        if (allWs.length === 0) return []

        const numericWs = allWs.filter(ws => ws.id > -1)
        return numericWs.filter(ws => ws.active || (ws.toplevels?.values?.length ?? 0) > 0)
    }

    Layout.alignment: Qt.AlignVCenter
    implicitWidth: pillBg.implicitWidth
    implicitHeight: pillBg.implicitHeight

    Rectangle {
        id: pillBg

        anchors.fill: parent
        implicitWidth: row.implicitWidth + Theming.spacingLg
        implicitHeight: row.implicitHeight + Theming.spacingSm
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.outline, 0.3)
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Theming.spacingSm

        Repeater {
            model: visibleWorkspaces

            Rectangle {
                id: wsDot

                required property var modelData
                property var ws: wsDot.modelData
                property bool isActive: wsDot.ws?.active ?? false

                width: Theming.iconSizeMd
                height: Theming.iconSizeMd
                radius: Theming.iconCircleSize / 2
                color: wsDot.isActive ? Theming.primary : Theming.surfaceContainerHigh

                Text {
                    anchors.centerIn: parent
                    text: wsDot.ws?.id ?? ""
                    color: wsDot.isActive ? Theming.primaryOn : Theming.outline
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSize
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        MatusLogger.log("WS", "Switching to workspace " + (wsDot.ws?.id ?? "?"));
                        Hyprland.dispatch("workspace " + wsDot.ws?.id);
                    }
                }
            }
        }
    }
}
