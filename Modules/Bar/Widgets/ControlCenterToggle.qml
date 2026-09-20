import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Status bar widget: network/bluetooth/audio icons on the left, active
// quick-action indicators (recording / Night Light / Keep Awake / DND) on the
// right. The slot pill is painted by the group chrome; the whole widget
// toggles the Control Center.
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
    readonly property real pad: Math.round(Theming.spacingMd * Theming.paddingMultiplier)
    readonly property int actionGap: Math.round(4 * Theming.spacingMultiplier)
    readonly property bool isRecording: MatusRecorderService.isRecording
    readonly property bool hasActiveActions: isRecording || MatusNightLightService.nightLightEnabled || MatusIdleService.idleInhibited || MatusNotificationService.dndEnabled

    implicitWidth: pillRow.implicitWidth + pad * 2
    implicitHeight: Theming.barPillHeight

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

            spacing: Math.round(Theming.spacingSm * Theming.paddingMultiplier)

            // Network status
            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSize
                text: root.wifiIcon
                color: (MatusNetworkService.wifiConnected || MatusNetworkService.ethernetConnected) ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            // Bluetooth status
            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSize
                text: root.bluetoothIcon
                color: MatusBluetoothService.btEnabled ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            // Audio status
            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSize
                text: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
                color: (MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0) ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : Theming.primary

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }

        // Quick-action indicators — recording, Night Light, Keep Awake, DND
        RowLayout {
            id: actionsRow

            visible: root.hasActiveActions
            spacing: Math.round(Theming.spacingSm * Theming.paddingMultiplier)

            // Recording dynamic status (pulsing dot + elapsed time)
            MatusIcon {
                visible: root.isRecording
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: MatusRecorderService.isPaused ? "pause" : "radio_button_checked"
                // purposely hardcoded
                color: MatusRecorderService.isPaused ? Theming.primary : "red"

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

            Text {
                visible: root.isRecording
                Layout.alignment: Qt.AlignVCenter
                text: MatusRecorderService.formattedElapsed
                font.family: Theming.fontFamilyMono
                font.pixelSize: Theming.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theming.surfaceOn
            }

            // Night Light indicator
            MatusIcon {
                visible: !root.isRecording && MatusNightLightService.nightLightEnabled
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: "bedtime"
                color: Theming.withAlpha(Theming.primary, 0.7)
            }

            // Keep Awake indicator
            MatusIcon {
                visible: !root.isRecording && MatusIdleService.idleInhibited
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: "coffee"
                color: Theming.withAlpha(Theming.primary, 0.7)
            }

            // DND indicator
            MatusIcon {
                visible: !root.isRecording && MatusNotificationService.dndEnabled
                Layout.alignment: Qt.AlignVCenter
                font.pixelSize: Theming.iconSizeSm
                text: "notifications_paused"
                color: Theming.withAlpha(Theming.error, 0.7)
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: MatusOverlays.toggleControlCenter()
    }
}
