import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Inputs

Item {
    id: root

    enum Mode {
        Default,
        Password,
        Credentials
    }

    // --- Public API ---
    property var barWindow: null
    property alias isOpen: overlay.isOpen
    property string title: ""
    property string subtitle: ""
    property string description: ""
    property string confirmLabel: "Confirm"
    property string cancelLabel: "Cancel"
    property bool showCancel: true
    property bool showConfirm: true
    property color confirmColor: Theming.primary
    property color confirmTextColor: Theming.primaryOn
    property bool confirmEnabled: true
    property int mode: MatusConfirmPopup.Mode.Default
    property int modalWidth: 400
    property bool closeOnConfirm: true
    property string errorText: ""

    // --- Mode-Derived States ---
    property bool showInput: mode === MatusConfirmPopup.Mode.Password || mode === MatusConfirmPopup.Mode.Credentials
    property string inputLabel: ""
    property alias inputText: inputField.text
    property bool inputPasswordToggle: mode === MatusConfirmPopup.Mode.Password || mode === MatusConfirmPopup.Mode.Credentials
    property bool inputPasswordVisible: false

    // --- Credentials Mode States ---
    property bool showIdentityInput: mode === MatusConfirmPopup.Mode.Credentials
    property string identityLabel: ""
    property alias identityText: identityField.text

    signal confirmed
    signal cancelled

    function show(t, sub, desc, btnLabel) {
        if (!barWindow)
            return;

        if (t !== undefined)
            title = t || "";

        if (sub !== undefined)
            subtitle = sub || "";

        if (desc !== undefined)
            description = desc || "";

        if (btnLabel !== undefined && btnLabel !== null && btnLabel !== "")
            confirmLabel = btnLabel;

        if (showInput) {
            inputText = "";
            inputPasswordVisible = false;
        }
        if (showIdentityInput)
            identityText = "";
        overlay.open();
        if (showInput || showIdentityInput)
            forceFocusInput();
    }

    function close() {
        overlay.close();
    }

    function forceFocusInput() {
        if (showInput || showIdentityInput)
            Qt.callLater(() => {
                // Focus identity first when present; password otherwise.
                if (showIdentityInput)
                    identityField.forceActiveFocus();
                else
                    inputField.forceActiveFocus();
            });
    }

    MatusCenteredOverlay {
        id: overlay

        barWindow: root.barWindow
        windowNamespace: "matushell:cc:popup"
        modalWidth: Math.min((barWindow && barWindow.screen) ? barWindow.screen.width - 80 : root.modalWidth, root.modalWidth)
        modalHeight: modalContent.implicitHeight + Theming.spacingXl * 2
        onCloseRequested: {
            root.cancelled();
            root.close();
        }

        ColumnLayout {
            id: modalContent

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.spacingXl
            spacing: Theming.spacingMd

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

                Text {
                    Layout.fillWidth: true
                    visible: root.subtitle !== ""
                    text: root.subtitle
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    elide: Text.ElideRight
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
                visible: root.showIdentityInput
                spacing: Theming.spacingSm

                Text {
                    Layout.fillWidth: true
                    visible: root.identityLabel !== ""
                    text: root.identityLabel
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                }

                StyledTextInput {
                    id: identityField

                    Layout.fillWidth: true
                    inputRadius: Theming.radius
                    onAccepted: {
                        if (root.showInput)
                            inputField.forceActiveFocus();
                    }
                    onTabPressed: event => {
                        if (root.showInput) {
                            event.accepted = true;
                            inputField.forceActiveFocus();
                        }
                    }
                    onBacktabPressed: event => {
                        if (root.showInput) {
                            event.accepted = true;
                            inputField.forceActiveFocus();
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.showInput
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
                    inputRadius: Theming.radius
                    passwordToggle: root.inputPasswordToggle
                    passwordVisible: root.inputPasswordVisible
                    onPasswordVisibleChanged: root.inputPasswordVisible = passwordVisible
                    onAccepted: {
                        if (root.confirmEnabled) {
                            root.confirmed();
                            if (root.closeOnConfirm)
                                root.close();
                        }
                    }
                    onTabPressed: event => {
                        if (root.showIdentityInput) {
                            event.accepted = true;
                            identityField.forceActiveFocus();
                        }
                    }
                    onBacktabPressed: event => {
                        if (root.showIdentityInput) {
                            event.accepted = true;
                            identityField.forceActiveFocus();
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
                    id: cancelButton

                    visible: root.showCancel
                    text: root.cancelLabel
                    buttonHeight: 32
                    textAlignment: Text.AlignHCenter
                    onClicked: {
                        root.cancelled();
                        root.close();
                    }
                }

                MatusButton {
                    id: confirmButton

                    visible: root.showConfirm
                    text: root.confirmLabel
                    enabled: root.confirmEnabled
                    customColor: root.confirmColor
                    customTextColor: root.confirmTextColor
                    buttonHeight: 32
                    textAlignment: Text.AlignHCenter
                    onClicked: {
                        root.confirmed();
                        if (root.closeOnConfirm)
                            root.close();
                    }
                }
            }
        }
    }
}
