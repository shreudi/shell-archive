pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.ControlCenter.Details as Details

// In-Sidebar modal dialog host that displays Wi-Fi, Bluetooth, and Audio device selection.
Item {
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
    visible: activeDialog !== "" || opacity > 0.01
    opacity: activeDialog !== "" ? 1.0 : 0.0
    z: 50

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Background dimming scrim
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.scrim, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    // Centered dialog card overlay (takes ~55% of sidebar height)
    Rectangle {
        id: dialogCard

        anchors.centerIn: parent
        width: parent.width
        height: Math.round(parent.height * 0.55)
        radius: Theming.radiusLg
        color: Theming.surface
        border.width: 1
        border.color: Theming.withAlpha(Theming.outlineVariant, 0.3)
        clip: true

        scale: root.activeDialog !== "" ? 1.0 : 0.92

        transform: Translate {
            y: root.activeDialog !== "" ? 0 : Math.round(16 * Theming.spacingMultiplier)

            Behavior on y {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        // Full-surface hover & click sink to consume clicks inside the dialog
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
                Layout.preferredHeight: Theming.rowHeightSlim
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
