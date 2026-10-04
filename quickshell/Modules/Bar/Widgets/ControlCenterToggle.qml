import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Status bar widget: network/bluetooth/audio icons on the left, then a bold dot
// spacer, then active quick-action indicators (Night Light / Keep Awake / DND)
// as flat primary icons. Recording keeps its own alert chip on the right.
MatusBarPillWidget {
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
    readonly property color recordRed: "#e53935"
    readonly property color recordWhite: "#ffffff"
    readonly property int actionGap: Math.round(6 * Theming.spacingMultiplier)
    readonly property bool hasQuickActions: MatusNightLightService.nightLightEnabled || MatusIdleService.idleInhibited || MatusNotificationService.dndEnabled
    readonly property bool isRecording: MatusRecorderService.isRecording
    readonly property bool hasActiveActions: isRecording || MatusNightLightService.nightLightEnabled || MatusIdleService.idleInhibited || MatusNotificationService.dndEnabled

    spacing: root.hasActiveActions ? root.actionGap : 0
    onClicked: MatusOverlays.toggleControlCenter()

    // Status icons — network, bluetooth, audio
    RowLayout {
        id: statusRow

        Layout.alignment: Qt.AlignVCenter
        spacing: Math.round(8 * Theming.spacingMultiplier)

        // Network status
        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Theming.iconSizeMd
            text: root.wifiIcon
            color: Theming.surfaceOn
        }

        // Bluetooth status
        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Theming.iconSizeMd
            text: root.bluetoothIcon
            color: Theming.surfaceOn
        }

        // Audio status
        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Theming.iconSizeMd
            text: MatusAudioService.outputMuted || MatusAudioService.outputVolume === 0 ? "volume_off" : "volume_up"
            color: Theming.surfaceOn
        }
    }

    // Dot spacer between status icons and active quick-action icons
    MatusText {
        visible: quickActionsRow.visible
        text: "•"
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.Bold
        color: Theming.surfaceOn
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

    // Active quick-action icons — flat primary glyphs, no container
    RowLayout {
        id: quickActionsRow

        visible: !root.isRecording && root.hasQuickActions
        Layout.alignment: Qt.AlignVCenter
        spacing: Math.round(6 * Theming.spacingMultiplier)

        // Night Light indicator
        MatusIcon {
            visible: MatusNightLightService.nightLightEnabled
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Theming.iconSizeSm
            text: "bedtime"
            color: Theming.primary
        }

        // Keep Awake indicator
        MatusIcon {
            visible: MatusIdleService.idleInhibited
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Theming.iconSizeSm
            text: "coffee"
            color: Theming.primary
        }

        // DND indicator
        MatusIcon {
            visible: MatusNotificationService.dndEnabled
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Theming.iconSizeSm
            text: "notifications_paused"
            color: Theming.primary
        }
    }
}
