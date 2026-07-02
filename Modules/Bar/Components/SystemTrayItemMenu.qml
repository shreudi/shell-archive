pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

StackView {
    id: root

    property var menuHandle: null
    property string trayTitle: ""
    property string trayIcon: ""

    signal triggered()

    implicitWidth: currentItem ? currentItem.implicitWidth : 260
    implicitHeight: currentItem ? currentItem.implicitHeight : 0
    clip: true
    initialItem: subMenuComponent

    pushEnter: Transition {
        PropertyAnimation {
            property: "x"
            from: root.width
            to: 0
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        PropertyAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    pushExit: Transition {
        PropertyAnimation {
            property: "x"
            to: -root.width
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        PropertyAnimation {
            property: "opacity"
            to: 0
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    popEnter: Transition {
        PropertyAnimation {
            property: "x"
            from: -root.width
            to: 0
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        PropertyAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    popExit: Transition {
        PropertyAnimation {
            property: "x"
            to: root.width
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        PropertyAnimation {
            property: "opacity"
            to: 0
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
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

        implicitWidth: 260
        implicitHeight: layoutColumn.implicitHeight + (isSubMenu ? backRow.height : headerRow.height) + Theming.spacingSm * 2

        Column {
            anchors.fill: parent
            spacing: 0
            padding: Theming.spacingSm

            // Submenu Back Row
            Rectangle {
                id: backRow

                width: parent.width - Theming.spacingSm * 2
                height: Math.round(28 * Theming.paddingMultiplier)
                radius: height / 2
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
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesMedium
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

            // Root Menu Header Row
            Item {
                id: headerRow

                width: parent.width - Theming.spacingSm * 2
                height: Math.round(28 * Theming.paddingMultiplier)
                visible: !subMenu.isSubMenu
                anchors.horizontalCenter: parent.horizontalCenter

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
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theming.outline
                    opacity: 0.2
                    anchors.bottom: parent.bottom
                }
            }

            Column {
                id: layoutColumn

                width: parent.width - Theming.spacingSm * 2
                spacing: 1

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
                        height: itemBg.modelData.isSeparator ? 1 + Theming.spacingSm * 2 : Math.round(28 * Theming.paddingMultiplier)
                        anchors.horizontalCenter: parent.horizontalCenter
                        radius: itemBg.modelData.isSeparator ? 0 : height / 2
                        color: !itemBg.modelData.isSeparator && itemMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, Theming.opacityHover) : "transparent"
                        opacity: itemBg.modelData.isSeparator ? 1 : (itemBg.modelData.enabled ? 1 : Theming.opacityDisabled)

                        Rectangle {
                            visible: itemBg.modelData.isSeparator
                            width: parent.width - Theming.spacingSm * 2
                            height: 1
                            color: Theming.outline
                            opacity: 0.2
                            anchors.centerIn: parent
                        }

                        MatusRipple {
                            id: itemRipple

                            anchors.fill: parent
                            cornerRadius: parent.radius
                            rippleColor: Theming.primary
                        }

                        RowLayout {
                            id: itemRowLayout

                            visible: !itemBg.modelData.isSeparator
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
                                    visible: itemBg.modelData.buttonType !== QsMenuButtonType.None
                                    font.family: Theming.fontFamilyIcon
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
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: itemBg.modelData.hasChildren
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
                            hoverEnabled: !itemBg.modelData.isSeparator && itemBg.modelData.enabled
                            cursorShape: itemBg.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onPressed: function(mouse) {
                                itemRipple.triggerRipple(mouse.x, mouse.y);
                            }
                            onClicked: {
                                if (itemBg.modelData.isSeparator || !itemBg.modelData.enabled)
                                    return ;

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
                    }
                }
            }
        }
    }
}
