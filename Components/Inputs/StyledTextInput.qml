import QtQuick
import qs.Core
import qs.Components.Buttons

Rectangle {
    id: root

    // --- Public API ---
    property string text: ""
    property string placeholderText: ""
    property bool passwordToggle: false
    property bool passwordVisible: false
    property bool inputEnabled: true
    property var validator: null
    property int echoMode: TextInput.Normal
    property int horizontalAlignment: Text.AlignLeft
    property var fontAxes: Theming.fontAxesRegular
    property bool showUnfocusedBorder: true
    property int inputRadius: Theming.radius
    readonly property bool acceptableInput: inputField.acceptableInput
    property alias textInput: inputField

    // --- Signals ---
    signal textEdited(string text)
    signal accepted
    signal tabPressed(var event)
    signal backtabPressed(var event)
    signal focusLost

    // --- JavaScript Functions ---
    function forceActiveFocus() {
        inputField.forceActiveFocus();
    }

    // --- Object Properties ---
    implicitWidth: Math.round(200 * Theming.paddingMultiplier)
    implicitHeight: Theming.rowHeightSlim
    radius: root.inputRadius
    color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
    border.color: inputField.activeFocus ? Theming.primary : Theming.outlineVariant
    border.width: inputField.activeFocus ? Math.max(1, Math.round(2 * Theming.paddingMultiplier)) : (root.showUnfocusedBorder ? Math.max(1, Math.round(1 * Theming.paddingMultiplier)) : 0)

    onTextChanged: {
        if (inputField.text !== text) {
            inputField.text = text;
        }
    }

    TextInput {
        id: inputField

        enabled: root.inputEnabled
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: root.passwordToggle ? Math.round(44 * Theming.paddingMultiplier) : Theming.spacingMd
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: root.fontAxes
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: root.horizontalAlignment
        clip: true
        echoMode: root.passwordToggle && !root.passwordVisible ? TextInput.Password : root.echoMode
        validator: root.validator
        onTextEdited: {
            root.text = text;
            root.textEdited(text);
        }
        onAccepted: root.accepted()
        onActiveFocusChanged: {
            if (!activeFocus) {
                root.focusLost();
            }
        }
        Keys.onTabPressed: event => root.tabPressed(event)
        Keys.onBacktabPressed: event => root.backtabPressed(event)

        Text {
            anchors.fill: parent
            visible: inputField.text.length === 0 && root.placeholderText.length > 0
            text: root.placeholderText
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: root.fontAxes
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: root.horizontalAlignment
        }
    }

    // password visibility toggle button
    MatusIconButton {
        visible: root.passwordToggle
        anchors.right: parent.right
        anchors.rightMargin: Theming.spacingSm
        anchors.verticalCenter: parent.verticalCenter
        buttonSize: Theming.iconSizeXXl
        iconSize: Theming.iconSize
        active: root.passwordVisible
        iconName: root.passwordVisible ? "visibility" : "visibility_off"
        onClicked: root.passwordVisible = !root.passwordVisible
    }
}
