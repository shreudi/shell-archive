import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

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

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        Layout.fillWidth: false
        implicitWidth: root.inputWidth
        height: Theming.rowHeightSlim
        radius: Theming.radiusSm
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        border.color: Theming.primary
        border.width: inputField.activeFocus ? 2 : 0

        TextInput {
            id: inputField

            enabled: root.inputEnabled
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingSm
            anchors.rightMargin: Theming.spacingSm
            anchors.verticalCenter: parent.verticalCenter
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesDemiBold
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            clip: true
            text: root.inputText
            onAccepted: {
                if (!root.inputValidator || acceptableInput)
                    root.textSubmitted(text.trim());

                inputField.focus = false;
            }
            onActiveFocusChanged: {
                if (activeFocus)
                    return;

                if (root.commitOnFocusLoss) {
                    if (text.trim() !== root.inputText)
                        root.textSubmitted(text.trim());
                } else if (root.inputValidator && !acceptableInput) {
                    text = Qt.binding(function () {
                        return root.inputText;
                    });
                }
            }
            validator: root.inputValidator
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
