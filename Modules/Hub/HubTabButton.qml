pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    required property int index
    required property var modelData

    property string iconName: modelData.icon
    property string title: modelData.title
    property string subtitle: modelData.subtitle
    property bool active: false

    signal clicked

    Layout.fillWidth: true
    implicitHeight: 56 * Theming.paddingMultiplier
    radius: height / 2
    color: root.active ? Theming.primaryContainer : (ma.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }

    // Icon + title/subtitle row
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        MatusIcon {
            text: root.iconName
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: root.title
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: root.active ? Theming.fontAxesMedium : Theming.fontAxesRegular
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: root.subtitle
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
