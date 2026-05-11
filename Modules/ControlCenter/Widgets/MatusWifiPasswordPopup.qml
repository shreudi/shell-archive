import "../../../Services" as MatusServices
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    property string ssid: ""
    property string password: ""
    property bool passwordVisible: false

    function show(targetSsid) {
        if (!barWindow)
            return;
        const screen = barWindow.screen;
        if (!screen)
            return;

        ssid = targetSsid || "";
        password = "";
        passwordVisible = false;
        panelWindow.screen = screen;
        panelWindow.visible = true;
        isOpen = true;
        MatusLogger.log("Net", "Prompting wifi password for " + ssid);
        Qt.callLater(() => {
            passwordInput.forceActiveFocus();
        });
    }

    function close() {
        if (!isOpen)
            return;
        isOpen = false;
        password = "";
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
        WlrLayershell.namespace: "matushell:cc:pwd"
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
                width: Math.min(parent.width - 80, 420)
                height: Math.min(parent.height - 80, 260)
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
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: Theming.spacingMd

                    Column {
                        width: parent.width
                        spacing: Theming.spacingSm

                        Text {
                            text: "Wi-Fi Password"
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeLg
                            font.bold: true
                        }

                        Text {
                            text: ssid
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: Theming.spacingSm

                        Text {
                            text: "Password"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                        }

                        Rectangle {
                            width: parent.width
                            height: 44
                            radius: Theming.radius
                            color: Theming.surfaceContainerHigh
                            border.color: passwordInput.activeFocus ? Theming.primary : Theming.outlineVariant
                            border.width: passwordInput.activeFocus ? 2 : 1

                            TextInput {
                                id: passwordInput

                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingSm
                                anchors.rightMargin: 44
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
                                echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password
                                objectName: "wifiPasswordInput"
                                text: root.password
                                onTextEdited: root.password = text
                                Keys.onReturnPressed: {
                                    if (root.password.length > 0) {
                                        MatusServices.MatusNetworkService.connectToWifiWithPassword(root.ssid, root.password);
                                        root.close();
                                    }
                                }
                            }

                            MatusIconButton {
                                id: toggleVisibility

                                anchors.right: parent.right
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                buttonSize: 28
                                iconSize: 14
                                active: true
                                iconName: root.passwordVisible ? "visibility_off" : "visibility"
                                onClicked: root.passwordVisible = !root.passwordVisible
                            }
                        }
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
                                width: Math.max(80, connectText.contentWidth + Theming.spacingMd * 2)
                                height: 32
                                radius: Theming.radius
                                color: connectArea.containsMouse ? Qt.darker(Theming.primary, 1.1) : Theming.primary
                                enabled: root.password.length > 0
                                opacity: enabled ? 1 : 0.5

                                Text {
                                    id: connectText

                                    anchors.centerIn: parent
                                    text: "Connect"
                                    color: Theming.primaryOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm
                                    font.bold: true
                                }

                                MouseArea {
                                    id: connectArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: parent.enabled
                                    onClicked: {
                                        if (!root.password.length)
                                            return;
                                        MatusServices.MatusNetworkService.connectToWifiWithPassword(root.ssid, root.password);
                                        root.close();
                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 150
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
