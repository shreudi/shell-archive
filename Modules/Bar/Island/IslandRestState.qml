pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Sliders
import qs.Components.Visual

// Compact rest state for the Dynamic Island:
// Dynamically cycles across:
// 1. Progress OSD (Volume / Brightness / Battery) matching exact OsdProgress styling
// 2. Text OSD (Network / Bluetooth / Caps Lock / Layout / Theme / Overlays) matching OsdText styling
// 3. Media Player (when audio is playing)
// 4. Clock / Date / Weather (default idle home state)
// OSD state comes from MatusOsdModel — the single reactive watcher shared with
// the standalone OSD window; this file is presentation only.
Item {
    id: root

    // --- Public API ---
    property bool isHovered: false
    property bool expanded: false

    // --- Local State ---
    // Media state
    readonly property var activePlayer: MatusMprisService.activePlayer
    readonly property bool hasMedia: activePlayer !== null && activePlayer.isPlaying
    readonly property string mediaTitle: activePlayer ? (activePlayer.trackTitle || "Playing") : ""
    readonly property string mediaArtist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string mediaText: mediaArtist !== "" ? (mediaTitle + " • " + mediaArtist) : mediaTitle

    // Clock state
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")

    // OSD state (shared model) — derived label for the progress pill
    readonly property string osdLabel: MatusOsdModel.progressMuted ? "Mute" : Math.round(MatusOsdModel.progressValue) + "%"

    // Active mode: 0 = Progress OSD, 1 = Text OSD, 2 = Media, 3 = Clock/Home
    readonly property int activeMode: MatusOsdModel.progressActive ? 0 : (MatusOsdModel.textActive ? 1 : (hasMedia ? 2 : 3))

    // --- Layout & Geometry ---
    implicitWidth: {
        if (activeMode === 0)
            return Math.round(360 * Theming.paddingMultiplier);
        if (activeMode === 1)
            return textOsdRow.implicitWidth + Math.round(32 * Theming.paddingMultiplier);
        if (activeMode === 2)
            return mediaRow.implicitWidth + Math.round(32 * Theming.paddingMultiplier);
        return clockRow.implicitWidth + Math.round(32 * Theming.paddingMultiplier);
    }
    implicitHeight: Theming.barHeight

    // System clock for time/date updates
    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // Centered content container hosting all modes
    Item {
        id: contentStack

        anchors.fill: parent

        // Mode 0: Progress OSD (Volume, Brightness, Battery) — exact OsdProgress styling
        RowLayout {
            id: progressOsdRow

            anchors.fill: parent
            anchors.leftMargin: Theming.spacingLg
            anchors.rightMargin: Theming.spacingLg
            spacing: Theming.spacingSm
            opacity: root.activeMode === 0 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: MatusOsdModel.progressIcon
                color: Theming.surfaceOn
                font.pixelSize: Theming.fontSizeTitle
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: Theming.spacingXs
            }

            MatusSlider {
                value: MatusOsdModel.progressValue / 100
                variant: MatusSlider.Variant.XXS
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
            }

            MatusText {
                text: root.osdLabel
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
                Layout.alignment: Qt.AlignVCenter
                Layout.minimumWidth: Math.round(38 * Theming.paddingMultiplier)
                horizontalAlignment: Text.AlignRight
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 1: Text OSD (Network, Bluetooth, Caps Lock, Layout) — exact OsdText styling
        RowLayout {
            id: textOsdRow

            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
            spacing: Theming.spacing
            opacity: root.activeMode === 1 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: MatusOsdModel.textIcon
                color: Theming.primary
                font.pixelSize: Theming.fontSizeTitle
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: MatusOsdModel.textText
                color: Theming.surfaceOn
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 2: Media Player Pill
        RowLayout {
            id: mediaRow

            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
            spacing: Theming.spacingSm
            opacity: root.activeMode === 2 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: (root.activePlayer && root.activePlayer.isPlaying) ? "graphic_eq" : "music_note"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.mediaText
                color: Theming.primary
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                elide: Text.ElideRight
                Layout.alignment: Qt.AlignVCenter
                Layout.maximumWidth: Math.round(220 * Theming.paddingMultiplier)
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 3: Clock & Date / Weather Home Pill
        RowLayout {
            id: clockRow

            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
            spacing: Theming.spacingSm
            opacity: root.activeMode === 3 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: "schedule"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.timeString
                color: Theming.primary
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: "•"
                color: Theming.primary
                opacity: 0.5
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.dateString
                color: Theming.primary
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            // Weather chip if available
            RowLayout {
                visible: MatusWeatherService.temperature !== ""
                spacing: Math.round(3 * Theming.fontMultiplier)
                Layout.alignment: Qt.AlignVCenter

                MatusText {
                    text: "•"
                    color: Theming.primary
                    opacity: 0.5
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                }

                MatusIcon {
                    text: MatusWeatherService.iconName
                    color: Theming.primary
                    font.pixelSize: Theming.iconSizeSm
                }

                MatusText {
                    text: MatusWeatherService.temperature
                    color: Theming.primary
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                }
            }
        }
    }
}
