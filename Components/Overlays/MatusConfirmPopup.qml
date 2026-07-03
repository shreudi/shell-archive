import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

Item {
    id: root

    enum Mode {
        Default,
        Password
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
    property bool showInput: mode === MatusConfirmPopup.Mode.Password
    property string inputLabel: ""
    property string inputText: ""
    property bool inputPasswordToggle: mode === MatusConfirmPopup.Mode.Password
    property bool inputPasswordVisible: false
    property int inputEchoMode: inputPasswordVisible ? TextInput.Normal : TextInput.Password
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
        overlay.open();
        if (showInput)
            forceFocusInput();
    }

    function close() {
        overlay.close();
    }

    function forceFocusInput() {
        if (showInput)
            Qt.callLater(() => {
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
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                    elide: Text.ElideRight
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.description !== ""
                text: root.description
                textFormat: Text.MarkdownText
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                wrapMode: Text.WordWrap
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
