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
    property bool isSubmitting: false
    property string errorMessage: ""
    property string bssid: ""
    property var _scrimEasing: Theming.panelOpenEasing

    function show(targetSsid, targetBssid) {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        ssid = targetSsid || "";
        bssid = targetBssid || "";
        password = "";
        passwordVisible = false;
        isSubmitting = false;
        errorMessage = "";
        panelWindow.screen = screen;
        panelWindow.visible = true;
        _scrimEasing = Theming.panelOpenEasing;
        isOpen = true;
        MatusLogger.log("Net", "Prompting wifi password for " + ssid);
        Qt.callLater(() => {
            passwordInput.forceActiveFocus();
        });
    }

    function close() {
        if (!isOpen)
            return ;

        const wasSubmitting = isSubmitting;
        _scrimEasing = Theming.panelCloseEasing;
        isOpen = false;
        password = "";
        isSubmitting = false;
        errorMessage = "";
        if (!wasSubmitting)
            MatusServices.MatusNetworkService.connectionStatus = "";

    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: panelWindow.visible = false
    }

    Connections {
        function onConnectionResult(status) {
            if (!root.isSubmitting)
                return ;

            if (status === "connected") {
                root.isSubmitting = false;
                root.errorMessage = "";
                root.close();
            } else if (status === "invalid_password") {
                root.isSubmitting = false;
                root.errorMessage = "Wrong password. Try again.";
                root.password = "";
                Qt.callLater(() => {
                    return passwordInput.forceActiveFocus();
                });
            } else if (status === "timeout") {
                root.isSubmitting = false;
                root.errorMessage = "Connection timed out.";
            } else if (status === "failed") {
                root.isSubmitting = false;
                root.errorMessage = "Connection failed. Try again.";
            }
        }

        target: MatusServices.MatusNetworkService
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
            color: Theming.withAlpha(Theming.scrim, Theming.opacityScrimModal)
            opacity: root.isOpen ? 1 : 0
            layer.enabled: true

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }

            Rectangle {
                id: modal

                anchors.centerIn: parent
                anchors.verticalCenterOffset: panelAnim.panelOffsetY
                width: Math.min(parent.width - 80, 420)
                height: Math.min(parent.height - 80, 220)
                color: Theming.surfaceContainer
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
                    anchors.margins: Theming.spacingXl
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

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                enabled: !root.isSubmitting
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: 44
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
                                echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password
                                objectName: "wifiPasswordInput"
                                text: root.password
                                onTextEdited: root.password = text
                                Keys.onReturnPressed: {
                                    if (root.password.length > 0 && !root.isSubmitting) {
                                        root.isSubmitting = true;
                                        root.errorMessage = "";
                                        MatusServices.MatusNetworkService.connectToWifi(root.ssid, root.password, root.bssid);
                                    }
                                }
                            }

                            MatusIconButton {
                                id: toggleVisibility

                                anchors.right: parent.right
                                anchors.rightMargin: Theming.spacingSm
                                anchors.verticalCenter: parent.verticalCenter
                                // Fixed compact size — inline visibility toggle
                                buttonSize: 28
                                iconSize: 14
                                active: true
                                iconName: root.passwordVisible ? "visibility_off" : "visibility"
                                onClicked: root.passwordVisible = !root.passwordVisible
                            }

                        }

                    }

                    Text {
                        visible: root.errorMessage !== ""
                        text: root.errorMessage
                        color: Theming.error
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm - 1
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
                                // Fixed compact height — inline action button
                                width: Math.max(70, cancelText.contentWidth + Theming.spacingMd * 2)
                                height: 32
                                radius: Theming.radius
                                color: cancelArea.containsMouse ? Theming.surfaceContainerHigh : "transparent"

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
                                // Fixed compact height — inline action button
                                width: Math.max(80, connectRow.width + Theming.spacingMd * 2)
                                height: 32
                                radius: Theming.radius
                                color: root.isSubmitting ? Theming.primary : (connectArea.containsMouse ? Qt.darker(Theming.primary, 1.1) : Theming.primary)
                                enabled: root.password.length > 0 && !root.isSubmitting
                                opacity: enabled ? 1 : Theming.opacityDisabled

                                Row {
                                    id: connectRow

                                    anchors.centerIn: parent
                                    spacing: Theming.spacingSm

                                    Text {
                                        visible: root.isSubmitting
                                        text: "sync"
                                        color: Theming.primaryOn
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: Theming.fontSizeSm

                                        RotationAnimator on rotation {
                                            running: root.isSubmitting
                                            loops: Animation.Infinite
                                            from: 0
                                            to: 360
                                            duration: 1000
                                        }

                                    }

                                    Text {
                                        id: connectText

                                        text: root.isSubmitting ? "Connecting..." : "Connect"
                                        color: Theming.primaryOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        font.bold: true
                                    }

                                }

                                MouseArea {
                                    id: connectArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: parent.enabled
                                    onClicked: {
                                        if (!root.password.length || root.isSubmitting)
                                            return ;

                                        root.isSubmitting = true;
                                        root.errorMessage = "";
                                        MatusServices.MatusNetworkService.connectToWifi(root.ssid, root.password, root.bssid);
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
