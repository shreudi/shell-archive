import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Overlays

Item {
    id: root

    // --- Local State ---
    property string title: ""
    property string description: ""
    property string inputLabel: ""
    property string errorText: ""
    property bool inputPasswordVisible: false
    property bool inputPasswordToggle: true
    property bool failurePending: false

    function forceFocusInput() {
        Qt.callLater(function () {
            inputField.forceActiveFocus();
        });
    }

    MatusFloatingWindow {
        id: authWindow

        title: "Authentication"
        visible: false
        implicitWidth: 460
        implicitHeight: Math.max(220, contentLayout.implicitHeight + Theming.spacingXl * 2)

        ColumnLayout {
            id: contentLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.spacingXl
            spacing: Theming.spacingMd
            focus: true

            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    const f = MatusPolkitService.activeFlow;
                    if (f) {
                        f.cancelAuthenticationRequest();
                    }
                    authWindow.visible = false;
                    event.accepted = true;
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Text {
                    Layout.fillWidth: true
                    text: root.title
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeHuge
                    font.variableAxes: Theming.fontAxesDemiBold
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.description !== ""
                text: root.description
                textFormat: Text.PlainText
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                wrapMode: Text.WordWrap
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Text {
                    Layout.fillWidth: true
                    visible: root.inputLabel !== ""
                    text: root.inputLabel
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                }

                StyledTextInput {
                    id: inputField

                    Layout.fillWidth: true
                    passwordToggle: root.inputPasswordToggle
                    passwordVisible: root.inputPasswordVisible
                    onPasswordVisibleChanged: root.inputPasswordVisible = passwordVisible
                    onAccepted: {
                        var f = MatusPolkitService.activeFlow;
                        var enabled = inputField.text.length > 0 && f && f.isResponseRequired;
                        if (enabled && f) {
                            f.submit(inputField.text);
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.errorText !== ""
                text: root.errorText
                color: Theming.error
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Theming.spacingSm

                MatusButton {
                    text: "Cancel"
                    buttonHeight: 32
                    textAlignment: Text.AlignHCenter
                    onClicked: {
                        var f = MatusPolkitService.activeFlow;
                        if (f) {
                            f.cancelAuthenticationRequest();
                        }
                        authWindow.visible = false;
                    }
                }

                MatusButton {
                    text: "Authenticate"
                    enabled: inputField.text.length > 0 && MatusPolkitService.activeFlow && MatusPolkitService.activeFlow.isResponseRequired
                    customColor: Theming.primary
                    customTextColor: Theming.primaryOn
                    buttonHeight: 32
                    textAlignment: Text.AlignHCenter
                    onClicked: {
                        var f = MatusPolkitService.activeFlow;
                        if (f) {
                            f.submit(inputField.text);
                        }
                    }
                }
            }
        }
    }

    Connections {
        function onAuthenticationRequestStarted() {
            var f = MatusPolkitService.activeFlow;
            if (!f)
                return;

            var user = f.selectedIdentity ? (f.selectedIdentity.displayName || f.selectedIdentity.string) : "";
            root.title = user ? "Authentication Required (" + user + ")" : "Authentication Required";
            root.description = f.message || "";
            root.inputLabel = f.inputPrompt || "Password:";
            root.inputPasswordVisible = f.responseVisible;
            root.inputPasswordToggle = !f.responseVisible;
            inputField.text = "";
            root.errorText = "";
            root.failurePending = false;
            failureTimer.stop();
            errorClearTimer.stop();
            authWindow.visible = true;
            root.forceFocusInput();
        }

        target: MatusPolkitService.agent
    }

    Connections {
        function onIsActiveChanged() {
            if (!MatusPolkitService.isActive) {
                authWindow.visible = false;
            }
        }

        target: MatusPolkitService
    }

    Connections {
        function onAuthenticationFailed() {
            root.errorText = "Authentication failed, please try again.";
            inputField.text = "";
            root.forceFocusInput();
            root.failurePending = true;
            failureTimer.restart();
        }

        function onSupplementaryMessageChanged() {
            if (root.failurePending)
                return;

            var f = MatusPolkitService.activeFlow;
            if (f && f.supplementaryMessage) {
                errorClearTimer.stop();
                root.errorText = f.supplementaryMessage;
            } else {
                errorClearTimer.restart();
            }
        }

        function onInputPromptChanged() {
            var f = MatusPolkitService.activeFlow;
            if (f && f.inputPrompt) {
                root.inputLabel = f.inputPrompt;
                root.inputPasswordVisible = f.responseVisible;
                root.inputPasswordToggle = !f.responseVisible;
                inputField.text = "";
            }
        }

        function onIsResponseRequiredChanged() {
            var f = MatusPolkitService.activeFlow;
            if (f && f.isResponseRequired) {
                root.forceFocusInput();
            }
        }

        target: MatusPolkitService.activeFlow
    }

    Timer {
        id: errorClearTimer

        interval: 3000
        onTriggered: root.errorText = ""
    }

    Timer {
        id: failureTimer

        interval: 3000
        onTriggered: {
            root.failurePending = false;
            var f = MatusPolkitService.activeFlow;
            root.errorText = (f && f.supplementaryMessage) ? f.supplementaryMessage : "";
        }
    }
}
