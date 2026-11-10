pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Media player tile supporting 2x1 compact, 2x2 card, and 4x2 hero footprints.
Rectangle {
    id: root

    // --- Public API ---
    property int effectiveSizeW: 4
    property int effectiveSizeH: 2
    property bool editMode: false

    readonly property bool is1x1: effectiveSizeW === 1 && effectiveSizeH === 1
    readonly property bool isWide: effectiveSizeW >= 2 && effectiveSizeH === 1
    readonly property bool isLarge: effectiveSizeH >= 2
    readonly property bool isHero: effectiveSizeW >= 4 && effectiveSizeH >= 2

    readonly property var player: MatusMprisService.activePlayer
    readonly property bool hasMedia: player !== null && (player.trackTitle !== "" || player.isPlaying)
    readonly property string title: hasMedia ? (player.trackTitle || "Unknown Title") : "No Media Playing"
    readonly property string artist: hasMedia ? (player.trackArtist || "Unknown Artist") : "Audio Idle"
    readonly property bool isPlaying: hasMedia && player.isPlaying

    anchors.fill: parent
    radius: Theming.radiusLg
    color: Theming.surfaceContainer
    border.width: 1
    border.color: Theming.withAlpha(Theming.surfaceVariantOn, root.editMode ? 0.35 : 0.0)
    clip: true

    Behavior on border.color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: MatusMotion.durationFastEffects
        }
    }

    // --- 2x1 Compact Layout ---
    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingSm
        spacing: Theming.spacingSm
        visible: root.isWide || root.is1x1

        // Album Art / Fallback Icon
        Rectangle {
            Layout.preferredWidth: Math.round(36 * Theming.paddingMultiplier)
            Layout.preferredHeight: width
            radius: Theming.radiusSm
            color: Theming.surfaceContainerHigh
            clip: true

            MatusMaskedImage {
                anchors.fill: parent
                radius: Theming.radiusSm
                source: root.hasMedia ? (root.player.artUrl || "") : ""
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.primary
                fallbackIconSize: Theming.iconSizeSm
            }
        }

        // Title & Artist
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            visible: !root.is1x1

            MatusText {
                Layout.fillWidth: true
                text: root.title
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                elide: Text.ElideRight
            }

            MatusText {
                Layout.fillWidth: true
                text: root.artist
                size: Theming.fontSizeSmall
                color: Theming.surfaceVariantOn
                elide: Text.ElideRight
            }
        }

        // Play / Pause Button
        Rectangle {
            Layout.preferredWidth: Math.round(32 * Theming.paddingMultiplier)
            Layout.preferredHeight: width
            radius: width / 2
            color: Theming.primary
            visible: root.hasMedia && !root.is1x1

            MatusIcon {
                anchors.centerIn: parent
                text: root.isPlaying ? "pause" : "play_arrow"
                color: Theming.primaryOn
                font.pixelSize: Theming.iconSizeSm
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                enabled: !root.editMode
                onClicked: {
                    if (root.player)
                        root.player.togglePlaying()
                }
            }
        }
    }

    // --- 2x2 and 4x2 Card Layout ---
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm
        visible: root.isLarge

        // Header: player identity & status
        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                Layout.preferredWidth: Math.round(28 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: width / 2
                color: Theming.primaryContainer

                MatusIcon {
                    anchors.centerIn: parent
                    text: "music_note"
                    color: Theming.primaryContainerOn
                    font.pixelSize: Theming.iconSizeSm
                }
            }

            MatusText {
                text: root.player ? (root.player.identity || "Media") : "Media"
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceVariantOn
                Layout.fillWidth: true
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Center / Hero: Artwork + Track details
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingMd

            // Album Artwork thumbnail
            Rectangle {
                Layout.preferredWidth: root.isHero ? Math.round(56 * Theming.paddingMultiplier) : Math.round(44 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: Theming.radius
                color: Theming.surfaceContainerHigh
                clip: true

                MatusMaskedImage {
                    anchors.fill: parent
                    radius: Theming.radius
                    source: root.hasMedia ? (root.player.artUrl || "") : ""
                    fallbackIcon: "music_note"
                    fallbackIconColor: Theming.primary
                    fallbackIconSize: Theming.iconSize
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                MatusText {
                    Layout.fillWidth: true
                    text: root.title
                    size: root.isHero ? Theming.fontSizeLarge : Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.artist
                    size: Theming.fontSizeSmall
                    color: Theming.surfaceVariantOn
                    elide: Text.ElideRight
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Playback Controls Row
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingLg

            Rectangle {
                Layout.preferredWidth: Math.round(36 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: width / 2
                color: Theming.surfaceContainerHigh
                opacity: root.hasMedia && root.player.canGoPrevious ? 1 : Theming.opacityDisabled

                MatusIcon {
                    anchors.centerIn: parent
                    text: "skip_previous"
                    color: Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeSm
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.editMode && root.hasMedia && root.player.canGoPrevious
                    onClicked: {
                        if (root.player)
                            root.player.previous()
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: width / 2
                color: Theming.primary
                opacity: root.hasMedia ? 1 : Theming.opacityDisabled

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.isPlaying ? "pause" : "play_arrow"
                    color: Theming.primaryOn
                    font.pixelSize: Theming.iconSize
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.editMode && root.hasMedia
                    onClicked: {
                        if (root.player)
                            root.player.togglePlaying()
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: Math.round(36 * Theming.paddingMultiplier)
                Layout.preferredHeight: width
                radius: width / 2
                color: Theming.surfaceContainerHigh
                opacity: root.hasMedia && root.player.canGoNext ? 1 : Theming.opacityDisabled

                MatusIcon {
                    anchors.centerIn: parent
                    text: "skip_next"
                    color: Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeSm
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.editMode && root.hasMedia && root.player.canGoNext
                    onClicked: {
                        if (root.player)
                            root.player.next()
                    }
                }
            }
        }
    }
}
