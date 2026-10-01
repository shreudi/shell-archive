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
import qs.Modules.Bar.Components

// Compact rest state for the Dynamic Island:
// Dynamically cycles across:
// 1. Progress OSD (Volume / Brightness / Battery) matching exact OsdProgress styling
// 2. Text OSD (Network / Bluetooth / Caps Lock / Layout / Theme / Overlays) matching OsdText styling
// 3. Media: rounded album art + elided title
// 4. Clock & glances (Bare bold time, weather and
//    battery glance chips beside it no icon, no separators, no date)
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

    // Clock state
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    readonly property bool batteryLow: MatusBatteryService.isPresent && !MatusBatteryService.isCharging && MatusBatteryService.percentage <= 15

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

        // Mode 1: Text OSD (Network, Bluetooth, Caps Lock, Layout) exact OsdText styling
        RowLayout {
            id: textOsdRow

            anchors.centerIn: parent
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

        // Mode 2: Media
        RowLayout {
            id: mediaRow

            anchors.centerIn: parent
            spacing: Theming.spacing
            opacity: root.activeMode === 2 ? 1 : 0
            visible: opacity > 0.01

            // Album art (rounded-rect crop, music_note placeholder)
            MatusMaskedImage {
                source: root.activePlayer ? root.activePlayer.trackArtUrl : ""
                sourceSize: Qt.size(width, height)
                Layout.preferredWidth: Math.round(30 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusSm
                color: Theming.surfaceVariant
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.primary
                fallbackIconSize: Math.round(width * 0.46)
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.mediaTitle
                color: Theming.surfaceOn
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                elide: Text.ElideRight
                Layout.alignment: Qt.AlignVCenter
                Layout.maximumWidth: Math.round(240 * Theming.paddingMultiplier)
            }

            // Mini frequency visualiser beside the track title. Holds a cava
            // reference only while media mode shows so the daemon stream sleeps
            // in every other island mode.
            MatusCavaBars {
                visible: root.activeMode === 2
                barCount: 5
                maxBarHeight: Math.round(16 * Theming.paddingMultiplier)
                Layout.alignment: Qt.AlignVCenter

                onVisibleChanged: visible ? MatusCavaService.retain() : MatusCavaService.release()
                Component.onCompleted: if (visible)
                    MatusCavaService.retain()
                Component.onDestruction: if (visible)
                    MatusCavaService.release()
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 3: Clock & glances — bare time, weather / battery beside it
        RowLayout {
            id: clockRow

            anchors.centerIn: parent
            spacing: Theming.spacingMd
            opacity: root.activeMode === 3 ? 1 : 0
            visible: opacity > 0.01

            MatusText {
                text: root.timeString
                color: Theming.surfaceOn
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                features: ({
                        "tnum": 1
                    })
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: "•"
                color: Theming.surfaceOn
                opacity: 0.5
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            // Weather glance
            RowLayout {
                visible: MatusWeatherService.temperature !== ""
                spacing: Math.round(6 * Theming.spacingMultiplier)
                Layout.alignment: Qt.AlignVCenter

                MatusText {
                    text: MatusWeatherService.temperature
                    color: Theming.surfaceOn
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                }

                MatusIcon {
                    text: MatusWeatherService.iconName
                    color: Theming.surfaceOn
                    font.pixelSize: Theming.iconSize
                }
            }

            MatusText {
                visible: MatusBatteryService.isPresent

                text: "•"
                color: Theming.surfaceOn
                opacity: 0.5
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            // Battery glance
            RowLayout {
                visible: MatusBatteryService.isPresent
                spacing: Theming.spacingXs
                Layout.alignment: Qt.AlignVCenter

                MatusText {
                    text: MatusBatteryService.percentage + "%"
                    color: root.batteryLow ? Theming.error : Theming.surfaceOn
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                }
            }
        }
    }
}
