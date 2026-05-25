import QtQuick
import QtQuick.Layouts
import qs.Core

Item {
    id: root

    property var model: []
    property int currentIndex: 0

    signal selected(int index)

    implicitHeight: Theming.rowHeightSlim
    implicitWidth: row.implicitWidth

    Row {
        id: row

        anchors.fill: parent
        spacing: 0

        Repeater {
            model: root.model

            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool isSelected: index === root.currentIndex
                readonly property bool isFirst: index === 0
                readonly property bool isLast: index === root.model.length - 1

                width: label.implicitWidth + Theming.spacingMd * 2
                height: parent.height
                topLeftRadius: isFirst ? Theming.radiusSm : 0
                topRightRadius: isLast ? Theming.radiusSm : 0
                bottomLeftRadius: isFirst ? Theming.radiusSm : 0
                bottomRightRadius: isLast ? Theming.radiusSm : 0
                color: isSelected ? Theming.secondaryContainer : Theming.surfaceContainerHighest

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: typeof modelData === "string" ? modelData : modelData.text
                    color: isSelected ? Theming.secondaryContainerOn : Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSize
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(index)
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort3
                    }

                }

            }

        }

    }

}
