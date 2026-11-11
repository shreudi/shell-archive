pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.ControlCenter.Details as Details

// In-Sidebar modal dialog host that displays Wi-Fi, Bluetooth, and Audio device selection.
Rectangle {
    id: root

    // --- Public API ---
    property string activeDialog: ""
    property var bar: null

    readonly property string dialogTitle: {
        switch (activeDialog) {
        case "wifi":
            return "Wi-Fi Networks"
        case "bluetooth":
            return "Bluetooth Devices"
        case "audioOutput":
            return "Output Devices"
        case "audioInput":
            return "Input Devices"
        default:
            return ""
        }
    }

    // --- Signals ---
    signal closeRequested

    anchors.fill: parent
    radius: Theming.radiusLg
    color: Theming.surface
    visible: activeDialog !== ""
    z: 50

    Behavior on opacity {
        NumberAnimation {
            duration: MatusMotion.durationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandardEffects
        }
    }

    // Full-surface hover & click sink to prevent click-through to underlying toggles
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: function (event) {
            event.accepted = true
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Top Navigation Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theming.rowHeightTall
            spacing: Theming.spacingSm

            Rectangle {
                Layout.preferredWidth: Math.round(36 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: width / 2
                color: Theming.surfaceContainerHigh

                MatusIcon {
                    anchors.centerIn: parent
                    text: "arrow_back"
                    color: Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeSm
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }

            MatusText {
                text: root.dialogTitle
                size: Theming.fontSizeLarge
                weight: MatusText.Weight.DemiBold
                Layout.fillWidth: true
            }
        }

        MatusDivider {
            Layout.fillWidth: true
        }

        // Dialog Content Viewport
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Loader {
                id: contentLoader

                anchors.fill: parent
                active: root.activeDialog !== ""

                sourceComponent: {
                    switch (root.activeDialog) {
                    case "wifi":
                        return wifiDialogComponent
                    case "bluetooth":
                        return bluetoothDialogComponent
                    case "audioOutput":
                        return audioOutputComponent
                    case "audioInput":
                        return audioInputComponent
                    default:
                        return null
                    }
                }
            }
        }
    }

    Component {
        id: wifiDialogComponent

        Details.NetworkDetail {
            bar: root.bar
        }
    }

    Component {
        id: bluetoothDialogComponent

        Details.BluetoothDetail {
            bar: root.bar
        }
    }

    Component {
        id: audioOutputComponent

        Details.AudioOutputDetail {}
    }

    Component {
        id: audioInputComponent

        Details.AudioInputDetail {}
    }
}
