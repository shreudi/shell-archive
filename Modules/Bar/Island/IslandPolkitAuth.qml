pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Visual

// Inline polkit authentication state for the Dynamic Island:
// the island morphs into a compact password prompt when a polkit request
// starts. Keyboard focus is engaged by DynamicIsland's popup registration;
// the PolkitDialog floating window is the fallback for non-island bar modes.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    // Reactive flow bindings: polkit D-Bus data (message, identity, prompt)
    // arrives async after isActive flips — bindings self-update when it lands,
    // so the island always shows full context (unlike a sync-on-open copy).
    readonly property var flow: MatusPolkitService.activeFlow
    readonly property string flowUser: (flow && flow.selectedIdentity) ? (flow.selectedIdentity.displayName || flow.selectedIdentity.string) : ""
    property string errorText: ""
    property bool inputPasswordVisible: flow ? flow.responseVisible : false
    property bool failurePending: false

    // --- JavaScript Functions ---
    function forceFocusInput() {
        Qt.callLater(function () {
            inputField.forceActiveFocus();
        });
    }

    function resetFields() {
        inputField.text = "";
        root.errorText = "";
        root.failurePending = false;
        failureTimer.stop();
        errorClearTimer.stop();
    }

    // --- Layout & Geometry ---
    // Fixed-width morph target (like the phone-island auth card): content-driven
    // width would feed wrapping text's natural width back into the island size.
    implicitWidth: Math.round(400 * Theming.paddingMultiplier)
    implicitHeight: authColumn.implicitHeight

    onIsOpenChanged: {
        if (isOpen) {
            resetFields();
            root.forceFocusInput();
        }
    }

    Keys.onEscapePressed: event => {
        var f = MatusPolkitService.activeFlow;
        if (f)
            f.cancelAuthenticationRequest();
        event.accepted = true;
    }

    ColumnLayout {
        id: authColumn

        anchors.fill: parent
        spacing: Theming.spacingMd

        MatusText {
            Layout.fillWidth: true
            text: root.flowUser ? "Authentication Required (" + root.flowUser + ")" : "Authentication Required"
            size: Theming.fontSizeLarge
            weight: MatusText.Weight.DemiBold
            wrapMode: Text.WordWrap
        }

        MatusText {
            Layout.fillWidth: true
            visible: root.flow && root.flow.message !== ""
            text: root.flow ? root.flow.message : ""
            textFormat: Text.PlainText
            color: Theming.surfaceVariantOn
            size: Theming.fontSizeSmallie
            wrapMode: Text.WordWrap
        }

        StyledTextInput {
            id: inputField

            Layout.fillWidth: true
            Layout.topMargin: Theming.spacingSm
            placeholderText: (root.flow && root.flow.inputPrompt) ? root.flow.inputPrompt : "Password"
            passwordToggle: root.flow ? !root.flow.responseVisible : true
            passwordVisible: root.inputPasswordVisible
            onPasswordVisibleChanged: root.inputPasswordVisible = passwordVisible
            onAccepted: {
                var f = MatusPolkitService.activeFlow;
                if (inputField.text.length > 0 && f && f.isResponseRequired)
                    f.submit(inputField.text);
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
            Layout.fillWidth: true
            Layout.topMargin: Theming.spacingSm
            spacing: Theming.spacingSm

            MatusButton {
                Layout.fillWidth: true
                text: "Cancel"
                size: MatusButton.Size.S
                textAlignment: Text.AlignHCenter
                onClicked: {
                    var f = MatusPolkitService.activeFlow;
                    if (f)
                        f.cancelAuthenticationRequest();
                }
            }

            MatusButton {
                Layout.fillWidth: true
                text: "Authenticate"
                enabled: inputField.text.length > 0 && MatusPolkitService.activeFlow && MatusPolkitService.activeFlow.isResponseRequired
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                size: MatusButton.Size.S
                textAlignment: Text.AlignHCenter
                onClicked: {
                    var f = MatusPolkitService.activeFlow;
                    if (f)
                        f.submit(inputField.text);
                }
            }
        }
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
            if (f && f.inputPrompt)
                inputField.text = "";
        }

        function onIsResponseRequiredChanged() {
            var f = MatusPolkitService.activeFlow;
            if (f && f.isResponseRequired)
                root.forceFocusInput();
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
