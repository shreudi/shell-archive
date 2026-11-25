import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Inputs

// Settings row with a styled text input box and optional reset button.
// Non-interactive MatusConnectedRow: icon + title/subtitle + right content,
// no hover/ripple. The input box has border-on-focus styling. On reset, the
// text binding is automatically re-established from inputText.
MatusConnectedRow {
    id: root

    // --- Public API ---
    property string inputText: ""
    property string placeholderText: ""
    property int inputWidth: 80
    property bool inputEnabled: true
    property var inputValidator: null
    property bool commitOnFocusLoss: false
    property bool isModified: false
    property bool showReset: true
    property bool showUnfocusedBorder: true
    property alias textInput: inputField

    // --- Signals ---
    signal textSubmitted(string text)
    signal resetClicked

    // --- Layout & Geometry ---
    interactive: false
    enabled: root.inputEnabled
    // Fixed tall height — the base's dynamic height would collapse to
    // rowHeight when no subtitle is set.
    height: Theming.rowHeightTall
    implicitHeight: Theming.rowHeightTall

    rightChildren: [
        StyledTextInput {
            id: inputField

            tone: root.effTone
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: false
            implicitWidth: root.inputWidth
            radius: Theming.radiusSm
            showUnfocusedBorder: root.showUnfocusedBorder
            horizontalAlignment: Text.AlignHCenter
            fontAxes: Theming.fontAxesDemiBold
            validator: root.inputValidator
            inputEnabled: root.inputEnabled
            placeholderText: root.placeholderText
            text: root.inputText
            onAccepted: {
                if (!root.inputValidator || acceptableInput)
                    root.textSubmitted(text.trim())

                textInput.focus = false
            }
            onFocusLost: {
                if (root.commitOnFocusLoss) {
                    if (text.trim() !== root.inputText)
                        root.textSubmitted(text.trim())
                } else if (root.inputValidator && !acceptableInput) {
                    text = Qt.binding(function () {
                        return root.inputText
                    })
                }
            }
        },
        MatusResetButton {
            tone: root.effTone
            Layout.alignment: Qt.AlignVCenter
            isModified: root.isModified && root.showReset
            enabled: root.inputEnabled
            onClicked: {
                root.resetClicked()
                inputField.text = Qt.binding(function () {
                    return root.inputText
                })
            }
        }
    ]
}
