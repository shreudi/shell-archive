import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Status bar widget: network/bluetooth/audio icons on the left, active
// quick-action indicators (recording / Night Light / Keep Awake / DND) housed
// in an expressive segmented chip on the right.
Item {
    id: root

    // --- Icon State ---
    // Wifi uses signal-strength bars when connected (network_wifi + network_wifi_N_bar
    // glyph family), so a link reads differently from plain "on".
    readonly property string wifiIcon: {
        if (MatusNetworkService.wifiConnected) {
            const pct = MatusNetworkService.wifiSignalStrength;
            if (pct > 75)
                return "network_wifi";

            if (pct > 50)
                return "network_wifi_3_bar";

            if (pct > 25)
                return "network_wifi_2_bar";

            return "network_wifi_1_bar";
        }

        if (MatusNetworkService.ethernetConnected)
            return "lan";

        return "signal_wifi_off";
    }
    readonly property string bluetoothIcon: MatusBluetoothService.connected ? "bluetooth_connected" : MatusBluetoothService.btEnabled ? "bluetooth" : "bluetooth_disabled"

    // --- Layout & Geometry ---
    // Purposely hardcoded
    readonly property color recordRed: "#e53935"
    readonly property color recordWhite: "#ffffff"
    readonly property real pad: Math.round(12 * Theming.paddingMultiplier)
    readonly property int actionGap: Math.round(6 * Theming.spacingMultiplier)
    readonly property bool isRecording: MatusRecorderService.isRecording
    readonly property bool hasActiveActions: isRecording || MatusNightLightService.nightLightEnabled || MatusIdleService.idleInhibited || MatusNotificationService.dndEnabled

    property real slotStartRadius: height / 2
    property real slotEndRadius: height / 2

    implicitWidth: pillRow.implicitWidth + pad * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    // Status icons + quick-action indicators
    RowLayout {
        id: pillRow

        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.hasActiveActions ? root.actionGap : 0

        // Status icons — network, bluetooth, audio
        RowLayout {
            id: statusRow

            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Network status
            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeMd
                text: root.wifiIcon
                color: (MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected) ? Theming.primary : Theming.outline

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            // Bluetooth status
            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeMd
                text: root.bluetoothIcon
                color: MatusBluetoothService.btEnabled ? Theming.primary : Theming.outline

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            // Audio status
            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeMd
                text: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
                color: (MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0) ? Theming.outline : Theming.primary

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }

        // Active recording chip — high-visibility alert container with pulsing dot
        Rectangle {
            id: recordingChip

            visible: root.isRecording
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: recordingRow.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
            implicitHeight: Math.round(24 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: Theming.withAlpha(root.recordRed, 0.16)
            scale: mouseArea.containsMouse ? 1.06 : 1

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            RowLayout {
                id: recordingRow

                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusIcon {
                    Layout.alignment: Qt.AlignVCenter
                    font.pixelSize: Theming.iconSizeSm
                    text: MatusRecorderService.isPaused ? "pause" : "radio_button_checked"
                    color: root.recordRed

                    SequentialAnimation on opacity {
                        running: root.isRecording && !MatusRecorderService.isPaused
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: Theming.opacityDisabled
                            duration: MatusMotion.durationLong2
                            easing.type: Easing.InOutQuad
                        }

                        NumberAnimation {
                            to: 1.0
                            duration: MatusMotion.durationLong2
                            easing.type: Easing.InOutQuad
                        }
                    }
                }

                MatusText {
                    Layout.alignment: Qt.AlignVCenter
                    text: MatusRecorderService.formattedElapsed
                    family: Theming.fontFamilyMono
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                    color: root.recordWhite
                }
            }
        }

        // Active quick-action chip — tonal container grouping active system toggles
        Rectangle {
            id: quickActionsChip

            visible: !root.isRecording && root.hasActiveActions
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: quickActionsRow.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
            implicitHeight: Math.round(24 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.primary, 0.14)
            scale: mouseArea.containsMouse ? 1.06 : 1

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            RowLayout {
                id: quickActionsRow

                anchors.centerIn: parent
                spacing: Math.round(6 * Theming.spacingMultiplier)

                // Night Light indicator
                MatusIcon {
                    visible: MatusNightLightService.nightLightEnabled
                    Layout.alignment: Qt.AlignVCenter
                    font.pixelSize: Theming.iconSizeSm
                    text: "bedtime"
                    color: Theming.primary

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }

                // Keep Awake indicator
                MatusIcon {
                    visible: MatusIdleService.idleInhibited
                    Layout.alignment: Qt.AlignVCenter
                    font.pixelSize: Theming.iconSizeSm
                    text: "coffee"
                    color: Theming.primary

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }

                // DND indicator
                MatusIcon {
                    visible: MatusNotificationService.dndEnabled
                    Layout.alignment: Qt.AlignVCenter
                    font.pixelSize: Theming.iconSizeSm
                    text: "notifications_paused"
                    color: Theming.primary

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        topLeftRadius: root.slotStartRadius
        bottomLeftRadius: root.slotStartRadius
        topRightRadius: root.slotEndRadius
        bottomRightRadius: root.slotEndRadius
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: MatusOverlays.toggleControlCenter()
    }
}
