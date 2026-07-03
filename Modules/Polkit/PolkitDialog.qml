import QtQuick
import qs.Core
import qs.Services
import qs.Components.Overlays

Item {
    id: root

    MatusConfirmPopup {
        id: confirmPopup

        readonly property var flow: MatusPolkitService.activeFlow

        barWindow: MatusOverlays.barContent
        closeOnConfirm: false
        inputPasswordToggle: true
        showInput: true
        inputLabel: flow ? (flow.inputPrompt || "Password:") : "Password:"
        title: {
            if (!flow)
                return "";
            var user = flow.selectedIdentity ? (flow.selectedIdentity.displayName || flow.selectedIdentity.string) : "";
            return user ? "Authentication Required (" + user + ")" : "Authentication Required";
        }
        subtitle: ""
        description: flow ? (flow.message || "") : ""
        errorText: flow && flow.failed ? "Authentication failed, please try again." : (flow ? (flow.supplementaryMessage || "") : "")
        confirmLabel: "Authenticate"
        confirmEnabled: inputText.length > 0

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
            confirmPopup.inputText = "";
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
            confirmPopup.inputText = "";
            confirmPopup.forceFocusInput();
        }

        function onIsResponseRequiredChanged() {
            var f = MatusPolkitService.activeFlow;
            if (f && f.isResponseRequired) {
                confirmPopup.forceFocusInput();
            }
        }

        target: MatusPolkitService.activeFlow
    }
}
