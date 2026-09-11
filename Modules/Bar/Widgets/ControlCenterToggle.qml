import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Two-pill bar widget: status icons (left) + active quick-action indicators (right).
// Right pill is only visible when at least one quick action (Night Light / Keep Awake / DND) is on.
// When right pill is hidden, the left pill is fully rounded on both sides (original look).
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
    readonly property real seamRadius: 2
    readonly property real padOuter: Math.round(Theming.spacingMd * Theming.paddingMultiplier)
    readonly property real padInner: Math.round(6 * Theming.paddingMultiplier)
    readonly property int pillGap: Math.round(4 * Theming.spacingMultiplier)
    readonly property bool isRecording: MatusRecorderService.isRecording
    readonly property bool hasActiveActions: isRecording || MatusNightLightService.nightLightEnabled || MatusIdleService.idleInhibited || MatusNotificationService.dndEnabled

    // Shared interaction state so hovering/pressing either pill highlights both.
    property bool pillHovered: false
    property bool pillPressed: false

    implicitWidth: pillRow.implicitWidth
    implicitHeight: Theming.barPillHeight
    Layout.alignment: Qt.AlignVCenter

    RowLayout {
        id: pillRow

        anchors.fill: parent
        spacing: root.hasActiveActions ? root.pillGap : 0

        // Status pill — network, bluetooth, audio icons.
        SubPill {
            id: statusPillWidget

            readonly property real leftPad: root.padOuter
            readonly property real rightPad: root.hasActiveActions ? root.padInner : root.padOuter

            Layout.alignment: Qt.AlignVCenter
            implicitWidth: leftPad + statusRow.implicitWidth + rightPad
            implicitHeight: Theming.barPillHeight
            topLeftRadius: implicitHeight / 2
            bottomLeftRadius: implicitHeight / 2
            topRightRadius: root.hasActiveActions ? root.seamRadius : implicitHeight / 2
            bottomRightRadius: root.hasActiveActions ? root.seamRadius : implicitHeight / 2
            externalHovered: root.pillHovered
            externalPressed: root.pillPressed
            onClicked: MatusOverlays.toggleControlCenter()
            onEntered: root.pillHovered = true
            onExited: root.pillHovered = statusPillWidget.containsMouse || actionsPillWidget.containsMouse

            RowLayout {
                id: statusRow

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: statusPillWidget.leftPad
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
        }

        // Actions pill — active quick-action indicators (Night Light, Keep Awake, DND).
        SubPill {
            id: actionsPillWidget

            readonly property real leftPad: root.padInner
            readonly property real rightPad: root.padOuter

            visible: root.hasActiveActions
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: leftPad + actionsRow.implicitWidth + rightPad
            implicitHeight: Theming.barPillHeight
            topLeftRadius: root.seamRadius
            bottomLeftRadius: root.seamRadius
            topRightRadius: implicitHeight / 2
            bottomRightRadius: implicitHeight / 2
            externalHovered: root.pillHovered
            externalPressed: root.pillPressed
            onClicked: MatusOverlays.toggleControlCenter()
            onEntered: root.pillHovered = true
            onExited: root.pillHovered = statusPillWidget.containsMouse || actionsPillWidget.containsMouse

            RowLayout {
                id: actionsRow

                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                // Optical nudge matching PowerProfileToggle's segmented right pill;
                // this pill only ever exists as the seam-side right segment.
                anchors.horizontalCenterOffset: -1.5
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
    }

    // Reusable pill background with per-corner radii, hover/press overlay, ripple, and click.
    component SubPill: Item {
        id: pill

        // --- Public API ---
        property real topLeftRadius: height / 2
        property real topRightRadius: height / 2
        property real bottomLeftRadius: height / 2
        property real bottomRightRadius: height / 2
        property bool externalHovered: false
        property bool externalPressed: false
        // Exposed so the root can check which pills are hovered when clearing shared state.
        readonly property alias containsMouse: pillMa.containsMouse
        readonly property real stateOpacity: (pillMa.containsPress || externalPressed) ? Theming.opacityPress : (pillMa.containsMouse || externalHovered) ? Theming.opacityHover : 0

        signal clicked
        signal entered
        signal exited

        // Background
        Rectangle {
            anchors.fill: parent
            topLeftRadius: pill.topLeftRadius
            topRightRadius: pill.topRightRadius
            bottomLeftRadius: pill.bottomLeftRadius
            bottomRightRadius: pill.bottomRightRadius
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
        }

        // Hover / press colour overlay
        Rectangle {
            anchors.fill: parent
            topLeftRadius: pill.topLeftRadius
            topRightRadius: pill.topRightRadius
            bottomLeftRadius: pill.bottomLeftRadius
            bottomRightRadius: pill.bottomRightRadius
            color: Theming.withAlpha(Theming.surfaceOn, pill.stateOpacity)

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }

        MatusRipple {
            anchors.fill: parent
            topLeftRadius: pill.topLeftRadius
            topRightRadius: pill.topRightRadius
            bottomLeftRadius: pill.bottomLeftRadius
            bottomRightRadius: pill.bottomRightRadius
        }

        MouseArea {
            id: pillMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: pill.entered()
            onExited: pill.exited()
            onPressed: function (mouse) {
                root.pillPressed = true;
                for (let i = 0; i < pill.children.length; i++) {
                    const c = pill.children[i];
                    if (typeof c.triggerRipple === "function") {
                        c.triggerRipple(mouse.x, mouse.y);
                        break;
                    }
                }
            }
            onReleased: root.pillPressed = false
            onClicked: pill.clicked()
        }
    }
}
