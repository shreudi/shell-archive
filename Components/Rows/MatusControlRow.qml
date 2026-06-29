import QtQuick
import qs.Core
import qs.Components.Buttons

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

    MatusRowLayout {
        id: rowLayout

        title: root.title
        subtitle: root.subtitle
        iconName: root.iconName
        active: root.active
        iconClickable: true
        activeIconTextColor: Theming.primary

        onIconClicked: {
            MatusLogger.log("Row", root.title + " icon clicked");
            root.iconClicked();
        }

        rightChildren: [
            Text {
                visible: root.expandable
                text: "expand_more"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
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
            },

            MatusToggleSwitch {
                checked: root.active
                onToggled: {
                    MatusLogger.log("Row", root.title + " toggle clicked");
                    root.toggleClicked();
                }
            }
        ]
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
