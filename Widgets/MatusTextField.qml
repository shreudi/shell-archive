import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property alias text: textInput.text
    property string placeholderText: ""
    property alias font: textInput.font
    property alias textColor: textInput.color
    property alias echoMode: textInput.echoMode
    property alias validator: textInput.validator
    property alias maximumLength: textInput.maximumLength
    property string leftIconName: ""
    property int leftIconSize: 20
    property color leftIconColor: Theme.textSecondary
    property color leftIconFocusedColor: Theme.primary
    property bool showClearButton: false
    property bool showPasswordToggle: false
    property bool passwordVisible: false
    property color backgroundColor: Theme.surfaceContainer
    property color focusedBorderColor: Theme.primary
    property color normalBorderColor: Theme.outline
    property color placeholderColor: Theme.textHint
    property int borderWidth: 1
    property int focusedBorderWidth: 2

    signal textEdited
    signal editingFinished
    signal accepted
    signal focusStateChanged(bool hasFocus)

    function forceActiveFocus() {
        textInput.forceActiveFocus()
    }

    function selectAll() {
        textInput.selectAll()
    }

    function clear() {
        textInput.clear()
    }

    width: 200
    height: Math.round(Theme.fontSizeBody * 3)
    radius: Theme.cornerRadius
    color: backgroundColor
    border.color: textInput.activeFocus ? focusedBorderColor : normalBorderColor
    border.width: textInput.activeFocus ? focusedBorderWidth : borderWidth

    MatusIcon {
        id: leftIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacingM
        anchors.verticalCenter: parent.verticalCenter
        iconName: root.leftIconName
        iconSize: root.leftIconSize
        color: textInput.activeFocus ? root.leftIconFocusedColor : root.leftIconColor
        visible: root.leftIconName !== ""

        Behavior on color {
            MatusColorAnim {
                duration: Theme.shortDuration
            }
        }
    }

    TextInput {
        id: textInput

        anchors.left: leftIcon.visible ? leftIcon.right : parent.left
        anchors.leftMargin: Theme.spacingM
        anchors.right: rightButtonsRow.visible ? rightButtonsRow.left : parent.right
        anchors.rightMargin: rightButtonsRow.visible ? Theme.spacingS : Theme.spacingM
        anchors.top: parent.top
        anchors.topMargin: Theme.spacingS
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.spacingS
        font.pixelSize: Theme.fontSizeBody
        font.family: Theme.defaultFontFamily
        color: Theme.textPrimary
        selectionColor: Theme.primaryContainer
        selectedTextColor: Theme.primary
        horizontalAlignment: TextInput.AlignLeft
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        clip: true
        activeFocusOnTab: true
        echoMode: root.passwordVisible ? TextInput.Normal : (root.showPasswordToggle ? TextInput.Password : TextInput.Normal)
        onTextChanged: root.textEdited()
        onEditingFinished: root.editingFinished()
        onAccepted: root.accepted()
        onActiveFocusChanged: root.focusStateChanged(activeFocus)

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.IBeamCursor
            acceptedButtons: Qt.NoButton
        }
    }

    Row {
        id: rightButtonsRow
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacingS
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingXS
        visible: showPasswordToggle || (showClearButton && text.length > 0)

        MatusActionButton {
            iconName: passwordVisible ? "visibility_off" : "visibility"
            iconSize: 14
            buttonSize: 20
            backgroundColor: "transparent"
            visible: showPasswordToggle
            onClicked: passwordVisible = !passwordVisible
        }

        MatusActionButton {
            iconName: "close"
            iconSize: 14
            buttonSize: 20
            backgroundColor: "transparent"
            visible: showClearButton && text.length > 0
            onClicked: textInput.text = ""
        }
    }

    Text {
        id: placeholderLabel
        anchors.fill: textInput
        text: root.placeholderText
        font: textInput.font
        color: placeholderColor
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: textInput.verticalAlignment
        visible: textInput.text.length === 0 && !textInput.activeFocus
        elide: Text.ElideRight
    }

    Behavior on border.color {
        MatusColorAnim {
            duration: Theme.shortDuration
            easing.bezierCurve: Theme.expressiveCurves.standard
        }
    }

    Behavior on border.width {
        MatusAnim {
            duration: Theme.shortDuration
        }
    }
}
