import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    property string title: ""
    property string subtitle: ""
    property string description: ""
    property string confirmLabel: "Confirm"
    property var _scrimEasing: Theming.panelOpenEasing

    signal confirmed()

    function show(t, sub, desc, btnLabel) {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        title = t || "";
        subtitle = sub || "";
        description = desc || "";
        confirmLabel = btnLabel || "Confirm";
        panelWindow.screen = screen;
        panelWindow.visible = true;
        _scrimEasing = Theming.panelOpenEasing;
        isOpen = true;
    }

    function close() {
        if (!isOpen)
            return ;

        _scrimEasing = Theming.panelCloseEasing;
        isOpen = false;
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: panelWindow.visible = false
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "matushell:cc:confirm"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: panelWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.scrim, 0.45)
            opacity: root.isOpen ? 1 : 0

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }

            Rectangle {
                id: modal

                anchors.centerIn: parent
                anchors.verticalCenterOffset: panelAnim.panelOffsetY
                width: Math.min(parent.width - 80, 400)
                height: modalContent.height + 40
                color: Theming.surfaceContainer
                border.color: Theming.outlineVariant
                border.width: 1
                radius: Theming.radiusLg
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.Center
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                Column {
                    id: modalContent

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 20
                    spacing: Theming.spacingMd

                    Text {
                        text: root.title
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeLg
                        font.bold: true
                    }

                    Text {
                        visible: root.subtitle !== ""
                        text: root.subtitle
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Text {
                        visible: root.description !== ""
                        text: root.description
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        width: parent.width
                        wrapMode: Text.WordWrap
                    }

                    Item {
                        width: parent.width
                        height: 36

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theming.spacingSm

                            Rectangle {
                                width: Math.max(70, cancelText.contentWidth + Theming.spacingMd * 2)
                                height: 32
                                radius: Theming.radius
                                color: cancelArea.containsMouse ? Theming.surfaceContainerHigh : "transparent"
                                border.color: Theming.outlineVariant
                                border.width: 1

                                Text {
                                    id: cancelText

                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm
                                    font.bold: true
                                }

                                MouseArea {
                                    id: cancelArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.close()
                                }

                            }

                            Rectangle {
                                width: Math.max(80, confirmBtnText.contentWidth + Theming.spacingMd * 2)
                                height: 32
                                radius: Theming.radius
                                color: confirmArea.containsMouse ? Qt.darker(Theming.error, 1.2) : Theming.error

                                Text {
                                    id: confirmBtnText

                                    anchors.centerIn: parent
                                    text: root.confirmLabel
                                    color: Theming.errorOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm
                                    font.bold: true
                                }

                                MouseArea {
                                    id: confirmArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.confirmed();
                                        root.close();
                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.animDurationShort
                                    }

                                }

                            }

                        }

                    }

                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.animDurationPanel
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._scrimEasing
                }

            }

        }

    }

}
