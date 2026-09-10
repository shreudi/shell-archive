pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

StackView {
    id: root

    // --- Public API ---
    property var menuHandle: null
    property string trayTitle: ""
    property string trayIcon: ""

    signal triggered

    implicitWidth: currentItem ? currentItem.implicitWidth : 260
    implicitHeight: currentItem ? currentItem.implicitHeight : 0
    clip: true
    initialItem: subMenuComponent

    pushEnter: SlideTransition {
        fromX: root.width
        toX: 0
    }

    pushExit: SlideTransition {
        fromX: 0
        toX: -root.width
    }

    popEnter: SlideTransition {
        fromX: -root.width
        toX: 0
    }

    popExit: SlideTransition {
        fromX: 0
        toX: root.width
    }

    // Submenu views differ in height: animate here (motion doc §3.1 — single
    // animation source) so the morph bubbles up through SystemTrayPopup's
    // plain contentHeight binding into the popout curtain and background.
    Behavior on implicitHeight {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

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
        readonly property real rowHeight: Math.round(28 * Theming.paddingMultiplier)
        readonly property bool showHeader: !isSubMenu && (root.trayTitle !== "" || root.trayIcon !== "")

        implicitWidth: 260
        implicitHeight: contentColumn.implicitHeight + Theming.spacingSm * 2

        MatusFadeFlickable {
            id: flickable

            anchors.fill: parent
            contentWidth: width
            contentHeight: contentColumn.implicitHeight + Theming.spacingSm * 2
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            ScrollBar.vertical: MatusScrollBar {
                flickable: flickable
                // make the scrollbar not overflow
                topPadding: Theming.spacingMd
                bottomPadding: Theming.spacingMd
                rightPadding: 2 * Theming.spacingMultiplier
            }

            Column {
                id: contentColumn

                y: Theming.spacingSm
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - Theming.spacingSm * 2
                spacing: Theming.spacingSm

                // Submenu Back Row
                Rectangle {
                    width: parent.width
                    height: subMenu.rowHeight
                    radius: height / 2
                    visible: subMenu.isSubMenu
                    color: backMouseArea.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingSm
                        anchors.rightMargin: Theming.spacingSm
                        spacing: Theming.spacingSm

                        MatusIcon {
                            font.pixelSize: Theming.fontSizeNormal
                            text: "keyboard_arrow_left"
                            color: Theming.primary
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: "Back"
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesMedium
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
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

                // Root Menu Header Row
                Item {
                    width: parent.width
                    height: subMenu.rowHeight
                    visible: subMenu.showHeader

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingSm
                        anchors.rightMargin: Theming.spacingSm
                        spacing: Theming.spacing

                        IconImage {
                            Layout.preferredWidth: Theming.iconSizeSm
                            Layout.preferredHeight: Theming.iconSizeSm
                            Layout.alignment: Qt.AlignVCenter
                            source: root.trayIcon
                            visible: root.trayIcon !== ""
                            asynchronous: true
                        }

                        Text {
                            text: root.trayTitle
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesDemiBold
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                    }

                    MenuDivider {
                        width: parent.width
                        anchors.bottom: parent.bottom
                    }
                }

                Column {
                    id: layoutColumn

                    width: parent.width
                    spacing: 2

                    QsMenuOpener {
                        id: menuOpener

                        menu: subMenu.handle
                    }

                    Repeater {
                        model: menuOpener.children

                        delegate: Rectangle {
                            id: itemBg

                            required property var modelData

                            width: parent.width
                            height: itemBg.modelData.isSeparator ? 1 + Theming.spacingSm * 2 : subMenu.rowHeight
                            radius: itemBg.modelData.isSeparator ? 0 : height / 2
                            color: !itemBg.modelData.isSeparator && itemMouseArea.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"
                            opacity: itemBg.modelData.isSeparator ? 1 : (itemBg.modelData.enabled ? 1 : Theming.opacityDisabled)

                            MenuDivider {
                                visible: itemBg.modelData.isSeparator
                                width: parent.width - Theming.spacingSm * 2
                                anchors.centerIn: parent
                            }

                            MatusRipple {
                                id: itemRipple

                                anchors.fill: parent
                                cornerRadius: parent.radius
                                rippleColor: Theming.surfaceOn
                            }

                            RowLayout {
                                visible: !itemBg.modelData.isSeparator
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacing

                                Item {
                                    visible: itemBg.modelData.buttonType !== QsMenuButtonType.None || itemBg.modelData.icon !== ""
                                    Layout.preferredWidth: Theming.iconSizeSm
                                    Layout.preferredHeight: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        visible: itemBg.modelData.buttonType !== QsMenuButtonType.None
                                        font.pixelSize: Theming.iconSizeSm
                                        text: {
                                            if (itemBg.modelData.buttonType === QsMenuButtonType.CheckBox)
                                                return itemBg.modelData.checkState === Qt.Checked ? "check_box" : "check_box_outline_blank";
                                            else if (itemBg.modelData.buttonType === QsMenuButtonType.RadioButton)
                                                return itemBg.modelData.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked";
                                            return "";
                                        }
                                        color: itemBg.modelData.checkState === Qt.Checked ? Theming.primary : Theming.surfaceVariantOn
                                    }

                                    IconImage {
                                        anchors.fill: parent
                                        visible: itemBg.modelData.buttonType === QsMenuButtonType.None && itemBg.modelData.icon !== ""
                                        source: itemBg.modelData.icon
                                        asynchronous: true
                                    }
                                }

                                Text {
                                    text: itemBg.modelData.text
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSmall
                                    font.variableAxes: Theming.fontAxesRegular
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }

                                MatusIcon {
                                    visible: itemBg.modelData.hasChildren
                                    font.pixelSize: Theming.iconSizeSm
                                    text: "keyboard_arrow_right"
                                    color: Theming.surfaceVariantOn
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: itemMouseArea

                                anchors.fill: parent
                                hoverEnabled: !itemBg.modelData.isSeparator && itemBg.modelData.enabled
                                cursorShape: itemBg.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onPressed: function (mouse) {
                                    itemRipple.triggerRipple(mouse.x, mouse.y);
                                }
                                onClicked: {
                                    if (itemBg.modelData.isSeparator || !itemBg.modelData.enabled)
                                        return;

                                    if (itemBg.modelData.hasChildren) {
                                        root.push(subMenuComponentNested, {
                                            "handle": itemBg.modelData
                                        });
                                    } else {
                                        itemBg.modelData.triggered();
                                        root.triggered();
                                    }
                                }
                            }

                            // Preheat submenu children (DBus fetch is async): without
                            // this the pushed view starts at ~0 height and crawls up,
                            // restarting the stack's height Behavior every frame — the
                            // morph reads as a snap. With children cached on the handle,
                            // currentItem.implicitHeight is settled at push time and the
                            // Behavior sees one clean write (same as pop).
                            QsMenuOpener {
                                menu: itemBg.modelData.hasChildren ? itemBg.modelData : null
                            }
                        }
                    }
                }
            }
        }
    }

    component SlideTransition: Transition {
        id: slideTransition

        property real fromX
        property real toX

        MatusAnim {
            property: "x"
            from: slideTransition.fromX
            to: slideTransition.toX
            type: MatusAnim.DefaultSpatial
        }
    }

    component MenuDivider: Rectangle {
        height: 1
        color: Theming.outline
        opacity: 0.2
    }
}
