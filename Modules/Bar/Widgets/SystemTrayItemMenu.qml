import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.Core
import qs.Components

StackView {
    id: root

    property var menuHandle: null

    signal triggered()

    implicitWidth: currentItem ? currentItem.implicitWidth : 180
    implicitHeight: currentItem ? currentItem.implicitHeight : 0
    pushEnter: Transition {}
    pushExit: Transition {}
    popEnter: Transition {}
    popExit: Transition {}
    initialItem: subMenuComponent

    Component {
        id: subMenuComponent

        SubMenuPanel {
            handle: root.menuHandle
            isSubMenu: false
        }
    }

    Component {
        id: subMenuComponentNested

        SubMenuPanel {
            isSubMenu: true
        }
    }

    component SubMenuPanel: Item {
        id: subMenu

        required property var handle
        property bool isSubMenu: false

        implicitWidth: 180
        implicitHeight: layoutColumn.implicitHeight + (isSubMenu ? backRow.height : 0) + Theming.spacingSm * 2

        Column {
            anchors.fill: parent
            spacing: 0
            padding: Theming.spacingSm

            Rectangle {
                id: backRow

                width: parent.width - Theming.spacingSm * 2
                height: Theming.rowHeightSlim
                radius: Theming.radiusSm
                visible: subMenu.isSubMenu
                color: backMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, Theming.opacityHover) : "transparent"
                anchors.horizontalCenter: parent.horizontalCenter

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingSm
                    spacing: Theming.spacingSm

                    Text {
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeNormal
                        text: "keyboard_arrow_left"
                        color: Theming.primary
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "Back"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
                        font.weight: Theming.fontWeightMedium
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: backMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pop()
                }
            }

            Column {
                id: layoutColumn

                width: parent.width
                spacing: 0

                QsMenuOpener {
                    id: menuOpener

                    menu: subMenu.handle
                }

                Repeater {
                    model: menuOpener.children
                    delegate: Rectangle {
                        id: itemBg

                        width: parent.width
                        height: modelData.isSeparator ? 1 + Theming.spacingSm * 2 : Theming.rowHeightSlim
                        radius: Theming.radiusSm
                        color: !modelData.isSeparator && itemMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, Theming.opacityHover) : "transparent"
                        opacity: modelData.isSeparator ? 1.0 : (modelData.enabled ? 1.0 : Theming.opacityDisabled)

                        Rectangle {
                            visible: modelData.isSeparator
                            width: parent.width - Theming.spacingSm * 2
                            height: 1
                            color: Theming.outlineVariant
                            opacity: Theming.opacityDisabled
                            anchors.centerIn: parent
                        }

                        RowLayout {
                            id: itemRowLayout

                            visible: !modelData.isSeparator
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            spacing: Theming.spacing

                            Item {
                                Layout.preferredWidth: Theming.iconSizeSm
                                Layout.preferredHeight: Theming.iconSizeSm
                                Layout.alignment: Qt.AlignVCenter

                                Text {
                                    anchors.centerIn: parent
                                    visible: modelData.buttonType !== QsMenuButtonType.None
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
                                    text: {
                                        if (modelData.buttonType === QsMenuButtonType.CheckBox) {
                                            return modelData.checkState === Qt.Checked ? "check_box" : "check_box_outline_blank";
                                        } else if (modelData.buttonType === QsMenuButtonType.RadioButton) {
                                            return modelData.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked";
                                        }
                                        return "";
                                    }
                                    color: modelData.checkState === Qt.Checked ? Theming.primary : Theming.surfaceVariantOn
                                }

                                Image {
                                    anchors.fill: parent
                                    visible: modelData.buttonType === QsMenuButtonType.None && modelData.icon !== ""
                                    source: modelData.icon
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                }
                            }

                            Text {
                                text: modelData.text
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                                font.weight: Theming.fontWeightNormal
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: modelData.hasChildren
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeSm
                                text: "keyboard_arrow_right"
                                color: Theming.surfaceVariantOn
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        MouseArea {
                            id: itemMouseArea

                            anchors.fill: parent
                            hoverEnabled: !modelData.isSeparator && modelData.enabled
                            cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (modelData.isSeparator || !modelData.enabled) return;

                                if (modelData.hasChildren) {
                                    root.push(subMenuComponentNested, {
                                        handle: modelData
                                    });
                                } else {
                                    modelData.triggered();
                                    root.triggered();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
