import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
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
    property bool isSubmitting: false
    property string errorMessage: ""
    property bool showInput: false
    property string inputLabel: ""
    property string inputText: ""
    property bool inputPasswordToggle: false
    property bool inputPasswordVisible: false
    property int inputEchoMode: inputPasswordVisible ? TextInput.Normal : TextInput.Password
    property int modalWidth: 400
    property bool closeOnConfirm: true

    signal confirmed()
    signal cancelled()

    function show(t, sub, desc, btnLabel) {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        if (t !== undefined) title = t || "";
        if (sub !== undefined) subtitle = sub || "";
        if (desc !== undefined) description = desc || "";
        if (btnLabel !== undefined && btnLabel !== null && btnLabel !== "") confirmLabel = btnLabel;

        if (showInput) {
            inputText = "";
            inputPasswordVisible = false;
            errorMessage = "";
            isSubmitting = false;
        }

        panelWindow.screen = screen;
        panelWindow.visible = true;
        isOpen = true;

        if (showInput) {
            Qt.callLater(() => {
                inputField.forceActiveFocus();
            });
        }
    }

    function close() {
        if (!isOpen)
            return ;

        isOpen = false;
        isSubmitting = false;
    }

    function forceFocusInput() {
        if (showInput) {
            Qt.callLater(() => {
                inputField.forceActiveFocus();
            });
        }
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: Theming.motionDurationFastSpatial
        spatialCurve: Theming.motionCurveDefaultSpatial
        onCloseFinished: panelWindow.visible = false
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "matushell:cc:popup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: panelWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.cancelled();
                root.close();
            }
        }

        Rectangle {
            id: modal

            anchors.centerIn: parent
            anchors.verticalCenterOffset: panelAnim.panelOffsetY
            width: Math.min(parent.width - 80, root.modalWidth)
            height: modalContent.implicitHeight + Theming.spacingXl * 2
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
            radius: Theming.radiusLg
            opacity: panelAnim.panelOpacity
            scale: panelAnim.panelScale
            transformOrigin: Item.Center
            layer.enabled: panelAnim._animating
            layer.smooth: panelAnim._animating
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.cancelled();
                    root.close();
                    event.accepted = true;
                }
            }

            MouseArea {
                anchors.fill: parent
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
                        font.weight: Theming.fontWeightDemiBold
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
                        height: 44
                        radius: Theming.radius
                        color: Theming.surfaceContainerHigh
                        border.color: inputField.activeFocus ? Theming.primary : Theming.outlineVariant
                        border.width: inputField.activeFocus ? 2 : 1

                        TextInput {
                            id: inputField

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            enabled: !root.isSubmitting
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: root.inputPasswordToggle ? 44 : Theming.spacingMd
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            echoMode: root.inputEchoMode
                            text: root.inputText
                            onTextEdited: root.inputText = text
                            Keys.onReturnPressed: {
                                if (root.confirmEnabled && !root.isSubmitting) {
                                    root.confirmed();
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
                            active: true
                            iconName: root.inputPasswordVisible ? "visibility_off" : "visibility"
                            onClicked: root.inputPasswordVisible = !root.inputPasswordVisible
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.errorMessage !== ""
                    text: root.errorMessage
                    color: Theming.error
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie - 1
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Theming.spacingSm

                    MatusButton {
                        id: cancelButton

                        visible: root.showCancel
                        text: root.cancelLabel
                        enabled: !root.isSubmitting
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
                        iconName: root.isSubmitting ? "sync" : ""
                        animateIconRotation: root.isSubmitting
                        showIcon: root.isSubmitting
                        enabled: root.confirmEnabled && !root.isSubmitting
                        customColor: root.confirmColor
                        customTextColor: root.confirmTextColor
                        buttonHeight: 32
                        textAlignment: Text.AlignHCenter
                        onClicked: {
                            root.confirmed();
                            if (root.closeOnConfirm) {
                                root.close();
                            }
                        }
                    }
                }
            }
        }
    }
}
