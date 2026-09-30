pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Overlays
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    readonly property alias authWindowVisible: authWindow.visible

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

    Component.onCompleted: {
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

    MatusFloatingWindow {
        id: authWindow

        title: "Authentication"
        visible: false
        implicitWidth: 460 * Theming.paddingMultiplier
        implicitHeight: contentLayout.implicitHeight + Theming.spacingXl * 2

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
                    authWindow.close();
                    event.accepted = true;
                }
            }

            MatusText {
                Layout.fillWidth: true
                text: root.title
                size: Theming.fontSizeHuge
                weight: MatusText.Weight.DemiBold
                wrapMode: Text.WordWrap
            }

            MatusText {
                Layout.fillWidth: true
                visible: root.description !== ""
                text: root.description
                textFormat: Text.PlainText
                color: Theming.surfaceVariantOn
                size: Theming.fontSizeSmallie
                wrapMode: Text.WordWrap
            }

            StyledTextInput {
                id: inputField

                Layout.fillWidth: true
                Layout.topMargin: Theming.spacingSm
                placeholderText: root.inputLabel !== "" ? root.inputLabel : "Password"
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

            RowLayout {
                Layout.fillWidth: true
                visible: root.errorText !== ""
                spacing: Theming.spacingSm

                MatusIcon {
                    Layout.alignment: Qt.AlignTop
                    text: "error"
                    color: Theming.error
                    font.pixelSize: Theming.fontSizeSmallie
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.errorText
                    color: Theming.error
                    size: Theming.fontSizeSmallie
                    wrapMode: Text.WordWrap
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: Theming.spacingSm
                spacing: Theming.spacingSm

                MatusButton {
                    text: "Cancel"
                    size: MatusButton.Size.S
                    textAlignment: Text.AlignHCenter
                    onClicked: {
                        var f = MatusPolkitService.activeFlow;
                        if (f) {
                            f.cancelAuthenticationRequest();
                        }
                        authWindow.close();
                    }
                }

                MatusButton {
                    text: "Authenticate"
                    enabled: inputField.text.length > 0 && MatusPolkitService.activeFlow && MatusPolkitService.activeFlow.isResponseRequired
                    customColor: Theming.primary
                    customTextColor: Theming.primaryOn
                    size: MatusButton.Size.S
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
        function onIsActiveChanged() {
            if (!MatusPolkitService.isActive) {
                authWindow.close();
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
