import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components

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

    height: Theming.rowHeightTall
    implicitHeight: height
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingLg
        anchors.rightMargin: Theming.spacingLg
        spacing: Theming.spacingMd

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: Theming.iconCircleSize
            height: Theming.iconCircleSize
            radius: Theming.iconCircleSize / 2
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.iconName
                color: root.active ? Theming.primary : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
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
            spacing: 2

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }

        Text {
            visible: root.expandable
            text: "expand_more"
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeSm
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
                    duration: Theming.plainDurationShort3
                }
            }
        }

        MatusToggleSwitch {
            Layout.alignment: Qt.AlignVCenter
            checked: root.active
            onToggled: {
                MatusLogger.log("Row", root.title + " toggle clicked");
                root.toggleClicked();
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
