import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property bool isError: false
    property string statusText: ""

    visible: statusText !== ""
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.margins: Theming.spacingMd
    height: statusRow.implicitHeight + Theming.spacingMd
    radius: Theming.radius
    color: Theming.surfaceContainerHighest
    opacity: visible ? 1 : 0
    z: 1

    // Status message layout
    RowLayout {
        id: statusRow

        anchors.centerIn: parent
        spacing: Theming.spacing

        MatusIcon {
            id: statusIcon

            text: root.isError ? "error" : "check_circle"
            color: root.isError ? Theming.error : Theming.primary
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: root.statusText
            color: root.isError ? Theming.error : Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 2
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
        }
    }
}
