import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property bool active: false
    property bool expandable: false
    property bool expanded: false

    signal toggleClicked()
    signal expandClicked()
    signal mainClicked()
    signal iconClicked()

    height: 48
    implicitHeight: height
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: 32
            height: 32
            radius: 16
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.iconName
                color: root.active ? Theming.primary : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MatusLogger.log("Row", root.title + " icon clicked");
                    root.iconClicked();
                }
            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

        }

        Text {
            visible: root.expandable
            text: "expand_more"
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
            rotation: root.expanded ? 180 : 0

            MouseArea {
                anchors.fill: parent
                visible: root.expandable
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MatusLogger.log("Row", root.title + " expand clicked");
                    root.expandClicked();
                }
            }

            Behavior on rotation {
                NumberAnimation {
                    duration: Theming.animDurationShort
                }

            }

        }

        Rectangle {
            id: togglePill

            Layout.alignment: Qt.AlignVCenter
            width: 44
            height: 24
            radius: 12
            color: root.active ? Theming.primary : Theming.outlineVariant

            Rectangle {
                width: 18
                height: 18
                radius: 9
                anchors.verticalCenter: parent.verticalCenter
                x: root.active ? (parent.width - width - 3) : 3
                color: root.active ? Theming.primaryOn : Theming.surfaceOn

                Behavior on x {
                    NumberAnimation {
                        duration: Theming.animDurationShort
                    }

                }

            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    MatusLogger.log("Row", root.title + " toggle clicked");
                    root.toggleClicked();
                }
            }

        }

    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            if (root.expandable) {
                MatusLogger.log("Row", root.title + " expand clicked");
                root.expandClicked();
                return ;
            }
            MatusLogger.log("Row", root.title + " main clicked");
            root.mainClicked();
        }
    }

}
