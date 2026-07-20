import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

Item {
    id: root

    enum Mode {
        Default,
        Password,
        Credentials
    }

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
    // Primary input (password in Password/Credentials modes).
    property bool showInput: mode === MatusConfirmPopup.Mode.Password || mode === MatusConfirmPopup.Mode.Credentials
    property string inputLabel: ""
    property string inputText: ""
    property bool inputPasswordToggle: mode === MatusConfirmPopup.Mode.Password || mode === MatusConfirmPopup.Mode.Credentials
    property bool inputPasswordVisible: false
    property int inputEchoMode: inputPasswordVisible ? TextInput.Normal : TextInput.Password
    // Identity input (Credentials mode only) — rendered above the primary input.
    property bool showIdentityInput: mode === MatusConfirmPopup.Mode.Credentials
    property string identityLabel: ""
    property string identityText: ""
    // EAP method picker (Credentials mode only) — PEAP/MSCHAPv2 (index 0) vs
    // TTLS/PAP (index 1). See MatusNetworkService._eapMethodArgs for the mapping.
    property bool showEapMethod: mode === MatusConfirmPopup.Mode.Credentials
    property int eapMethodIndex: 0
    // Optional CA certificate path (Credentials mode only). Empty = no server-
    // cert validation (works for networks without a published CA cert). When
    // set, the cert is pinned on connect to protect against rogue-AP attacks.
    property bool showCaCertInput: mode === MatusConfirmPopup.Mode.Credentials
    property string caCertText: ""
    property int modalWidth: 400
    property bool closeOnConfirm: true
    property string errorText: ""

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
        if (showEapMethod)
            eapMethodIndex = 0;
        if (showCaCertInput)
            caCertText = "";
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
                visible: root.showEapMethod
                spacing: Theming.spacingSm

                Text {
                    Layout.fillWidth: true
                    text: "EAP method"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                }

                MatusConnectedButton {
                    Layout.alignment: Qt.AlignHCenter
                    buttonHeight: Theming.rowHeightSlim
                    mode: MatusConnectedButton.Mode.TextOnly
                    fontSize: Theming.fontSizeSmall
                    model: ["PEAP", "TTLS"]
                    currentIndex: root.eapMethodIndex
                    onSelected: function (index) {
                        root.eapMethodIndex = index;
                    }
                }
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

                Rectangle {
                    Layout.fillWidth: true
                    height: Theming.rowHeightSlim
                    radius: Theming.radius
                    color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
                    border.color: identityField.activeFocus ? Theming.primary : Theming.outlineVariant
                    border.width: identityField.activeFocus ? 2 : 1

                    TextInput {
                        id: identityField

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        text: root.identityText
                        onTextEdited: root.identityText = text
                        Keys.onReturnPressed: {
                            // Move focus to the password field instead of submitting.
                            if (root.showInput)
                                inputField.forceActiveFocus();
                        }
                        Keys.onTabPressed: event => {
                            // Tab forward to the password field
                            if (root.showInput) {
                                event.accepted = true;
                                inputField.forceActiveFocus();
                            }
                        }
                        Keys.onBacktabPressed: event => {
                            // Another one to allow cycle back and forth between text input.
                            if (root.showInput) {
                                event.accepted = true;
                                inputField.forceActiveFocus();
                            }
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

                Rectangle {
                    Layout.fillWidth: true
                    height: Theming.rowHeightSlim
                    radius: Theming.radius
                    color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
                    border.color: inputField.activeFocus ? Theming.primary : Theming.outlineVariant
                    border.width: inputField.activeFocus ? 2 : 1

                    TextInput {
                        id: inputField

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: root.inputPasswordToggle ? 44 : Theming.spacingMd
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        echoMode: root.inputEchoMode
                        text: root.inputText
                        onTextEdited: root.inputText = text
                        Keys.onReturnPressed: {
                            if (root.confirmEnabled) {
                                root.confirmed();
                                if (root.closeOnConfirm)
                                    root.close();
                            }
                        }
                        Keys.onTabPressed: event => {
                            // Tab wraps back to the identity field so the user
                            // can cycle between the two inputs.
                            if (root.showIdentityInput) {
                                event.accepted = true;
                                identityField.forceActiveFocus();
                            }
                        }
                        Keys.onBacktabPressed: event => {
                            // Shift+Tab back to the identity field when present.
                            if (root.showIdentityInput) {
                                event.accepted = true;
                                identityField.forceActiveFocus();
                            }
                        }
                    }

                    MatusIconButton {
                        id: toggleVisibility

                        visible: root.inputPasswordToggle
                        anchors.right: parent.right
                        anchors.rightMargin: Theming.spacingSm
                        anchors.verticalCenter: parent.verticalCenter
                        buttonSize: 28
                        iconSize: 14
                        flat: true
                        active: root.inputPasswordVisible
                        iconName: root.inputPasswordVisible ? "visibility" : "visibility_off"
                        onClicked: root.inputPasswordVisible = !root.inputPasswordVisible
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.showCaCertInput
                spacing: Theming.spacingSm

                Text {
                    Layout.fillWidth: true
                    text: "CA certificate (optional)"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Theming.rowHeightSlim
                    radius: Theming.radius
                    color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
                    border.color: caCertField.activeFocus ? Theming.primary : Theming.outlineVariant
                    border.width: caCertField.activeFocus ? 2 : 1

                    TextInput {
                        id: caCertField

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        text: root.caCertText
                        onTextEdited: root.caCertText = text
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Leave empty unless your network requires it. A certificate protects your credentials on untrusted networks."
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    wrapMode: Text.WordWrap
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
