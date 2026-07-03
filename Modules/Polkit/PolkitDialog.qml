import QtQuick
import qs.Core
import qs.Services
import qs.Components.Overlays

Item {
    id: root

    property bool failurePending: false

    MatusConfirmPopup {
        id: confirmPopup

        barWindow: MatusOverlays.barContent
        mode: MatusConfirmPopup.Mode.Password
        closeOnConfirm: false
        confirmLabel: "Authenticate"
        confirmEnabled: inputText.length > 0 && MatusPolkitService.activeFlow && MatusPolkitService.activeFlow.isResponseRequired

        onConfirmed: {
            var f = MatusPolkitService.activeFlow;
            if (f) {
                f.submit(inputText);
            }
        }

        onCancelled: {
            var f = MatusPolkitService.activeFlow;
            if (f) {
                f.cancelAuthenticationRequest();
            }
        }
    }

    Connections {
        function onAuthenticationRequestStarted() {
            var f = MatusPolkitService.activeFlow;
            if (!f)
                return;

            // TODO: add identity picker when f.identities.length > 1
            var user = f.selectedIdentity ? (f.selectedIdentity.displayName || f.selectedIdentity.string) : "";
            confirmPopup.title = user ? "Authentication Required (" + user + ")" : "Authentication Required";
            confirmPopup.description = f.message || "";
            confirmPopup.inputLabel = f.inputPrompt || "Password:";
            confirmPopup.inputPasswordVisible = f.responseVisible;
            confirmPopup.inputPasswordToggle = !f.responseVisible;
            confirmPopup.inputText = "";
            confirmPopup.errorText = "";
            root.failurePending = false;
            failureTimer.stop();
            errorClearTimer.stop();
            confirmPopup.show();
        }

        target: MatusPolkitService.agent
    }

    Connections {
        function onIsActiveChanged() {
            if (!MatusPolkitService.isActive) {
                confirmPopup.close();
            }
        }

        target: MatusPolkitService
    }

    Connections {
        function onAuthenticationFailed() {
            confirmPopup.errorText = "Authentication failed, please try again.";
            confirmPopup.inputText = "";
            confirmPopup.forceFocusInput();
            root.failurePending = true;
            failureTimer.restart();
        }

        function onSupplementaryMessageChanged() {
            if (root.failurePending)
                return;

            var f = MatusPolkitService.activeFlow;
            if (f && f.supplementaryMessage) {
                errorClearTimer.stop();
                confirmPopup.errorText = f.supplementaryMessage;
            } else {
                errorClearTimer.restart();
            }
        }

        function onInputPromptChanged() {
            var f = MatusPolkitService.activeFlow;
            if (f && f.inputPrompt) {
                confirmPopup.inputLabel = f.inputPrompt;
                confirmPopup.inputPasswordVisible = f.responseVisible;
                confirmPopup.inputPasswordToggle = !f.responseVisible;
                confirmPopup.inputText = "";
            }
        }

        function onIsResponseRequiredChanged() {
            var f = MatusPolkitService.activeFlow;
            if (f && f.isResponseRequired) {
                confirmPopup.forceFocusInput();
            }
        }

        target: MatusPolkitService.activeFlow
    }

    Timer {
        id: errorClearTimer

        interval: 3000
        onTriggered: confirmPopup.errorText = ""
    }

    Timer {
        id: failureTimer

        interval: 3000
        onTriggered: {
            root.failurePending = false;
            var f = MatusPolkitService.activeFlow;
            confirmPopup.errorText = (f && f.supplementaryMessage) ? f.supplementaryMessage : "";
        }
    }
}
