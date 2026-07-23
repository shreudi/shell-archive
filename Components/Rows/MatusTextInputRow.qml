import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Inputs

// Settings row with a styled text input box and optional reset button.
// Follows the MatusSettingsRow pattern: icon + title/subtitle + right content.
// The input box has border-on-focus styling. On reset, the text binding is
// automatically re-established from inputText.
MatusSettingsRow {
    id: root

    property string inputText: ""
    property int inputWidth: 80
    property bool inputEnabled: true
    property var inputValidator: null
    property bool commitOnFocusLoss: false
    property bool isModified: false
    property bool showReset: true
    property alias textInput: inputField

    signal textSubmitted(string text)
    signal resetClicked

    StyledTextInput {
        id: inputField

        Layout.alignment: Qt.AlignVCenter
        Layout.fillWidth: false
        implicitWidth: root.inputWidth
        inputRadius: Theming.radiusSm
        showUnfocusedBorder: false
        horizontalAlignment: Text.AlignHCenter
        fontAxes: Theming.fontAxesDemiBold
        validator: root.inputValidator
        inputEnabled: root.inputEnabled
        text: root.inputText
        onTextEdited: t => root.inputText = t
        onAccepted: {
            if (!root.inputValidator || acceptableInput)
                root.textSubmitted(text.trim());

            textInput.focus = false;
        }
        onFocusLost: {
            if (root.commitOnFocusLoss) {
                if (text.trim() !== root.inputText)
                    root.textSubmitted(text.trim());
            } else if (root.inputValidator && !acceptableInput) {
                text = Qt.binding(function () {
                    return root.inputText;
                });
            }
        }
    }

    MatusResetButton {
        Layout.alignment: Qt.AlignVCenter
        isModified: root.isModified && root.showReset
        enabled: root.inputEnabled
        onClicked: {
            root.resetClicked();
            inputField.text = Qt.binding(function () {
                return root.inputText;
            });
        }
    }
}
