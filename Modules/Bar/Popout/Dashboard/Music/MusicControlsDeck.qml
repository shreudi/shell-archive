pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Bar.Popout.MediaPlayer.Components

// Playback controls deck for the Dashboard music view:
// houses the M3 sinusoidal wave seek slider and the centered M3 Expressive control pill.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var player: null
    property bool lyricsActive: false

    // --- Signals ---
    signal lyricsToggled

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingLg
        spacing: Theming.spacingMd

        // Sinusoidal Wave Seek Slider Row
        RowLayout {
            id: seekbarRow

            Layout.fillWidth: true
            spacing: Theming.spacingMd

            transform: Translate {
                id: seekbarSlide
            }

            RevealAnim {
                target: seekbarRow
                trigger: root.isOpen
                slide: seekbarSlide
                vertical: true
                offset: -Math.round(14 * Theming.paddingMultiplier)
                delayBase: 60
            }

            MatusText {
                text: MatusMprisService.lengthStr(root.player ? root.player.position : 0)
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                size: Theming.fontSizeSmall
                Layout.alignment: Qt.AlignVCenter
            }

            MatusWaveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                revealActive: root.isOpen
                value: root.player ? root.player.position : 0
                from: 0
                to: root.player && root.player.lengthSupported ? Math.max(0.1, root.player.length) : 0.1
                isPlaying: root.player ? root.player.isPlaying : false
                seekEnabled: root.player ? root.player.canSeek && root.player.positionSupported : false
                onSeekRequested: pos => {
                    if (root.player && root.player.canSeek && root.player.positionSupported)
                        root.player.position = pos;
                }
            }

            MatusText {
                text: MatusMprisService.lengthStr(root.player && root.player.lengthSupported ? root.player.length : 0)
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                size: Theming.fontSizeSmall
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // M3 Expressive Control Pill Deck
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: controlsContainer.height
            Layout.alignment: Qt.AlignHCenter

            Item {
                id: controlsContainer

                readonly property real buttonSize: Math.round(68 * Theming.paddingMultiplier)
                readonly property real pillHeight: controlsContainer.buttonSize
                readonly property real buttonSpacing: Math.round(-8 * Theming.spacingMultiplier)

                anchors.centerIn: parent
                width: controlsRow.implicitWidth
                height: controlsContainer.pillHeight

                RevealAnim {
                    target: controlsContainer
                    trigger: root.isOpen
                    fromScale: 0.85
                    delayBase: 120
                }

                // Pill background container
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                }

                RowLayout {
                    id: controlsRow

                    anchors.verticalCenter: parent.verticalCenter
                    spacing: controlsContainer.buttonSpacing

                    // Shuffle button
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Square
                        pressedShape: MaterialShape.Shape.Circle
                        iconName: "shuffle"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        active: root.player ? root.player.shuffle : false
                        visible: root.player ? root.player.shuffleSupported : false
                        pressedRevertInterval: 200
                        morphDuration: 200
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player)
                                root.player.shuffle = !root.player.shuffle;
                        }
                    }

                    // Skip previous button
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Circle
                        pressedShape: MaterialShape.Shape.Square
                        iconName: "skip_previous"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            MatusMprisService.previousOrRewind();
                            playPauseBtn.playReveal();
                        }
                    }

                    // Main Play / Pause spring morph button
                    PlayPauseButton {
                        id: playPauseBtn

                        isPlaying: root.player ? root.player.isPlaying : false
                        revealActive: root.isOpen
                        pausedBaseSize: Math.round(controlsContainer.buttonSize / Theming.paddingMultiplier * 1.05)
                        playingBaseSize: Math.round(controlsContainer.buttonSize / Theming.paddingMultiplier * 1.55)
                        iconSize: Theming.iconSizeXl
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    // Skip next button
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Circle
                        pressedShape: MaterialShape.Shape.Square
                        iconName: "skip_next"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player)
                                root.player.next();
                            playPauseBtn.playReveal();
                        }
                    }

                    // Repeat / Loop button
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Square
                        pressedShape: MaterialShape.Shape.Circle
                        iconName: root.player && root.player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        active: root.player ? root.player.loopState !== MprisLoopState.None : false
                        visible: root.player ? root.player.loopSupported : false
                        pressedRevertInterval: 200
                        morphDuration: 200
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            if (root.player) {
                                if (root.player.loopState === MprisLoopState.None)
                                    root.player.loopState = MprisLoopState.Playlist;
                                else if (root.player.loopState === MprisLoopState.Playlist)
                                    root.player.loopState = MprisLoopState.Track;
                                else
                                    root.player.loopState = MprisLoopState.None;
                            }
                        }
                    }

                    // Lyrics stage toggle
                    MediaShapeButton {
                        shape: MaterialShape.Shape.Square
                        pressedShape: MaterialShape.Shape.Circle
                        iconName: "lyrics"
                        buttonSize: controlsContainer.buttonSize
                        iconSize: Theming.iconSizeMd
                        active: root.lyricsActive
                        pressedRevertInterval: 200
                        morphDuration: 200
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: root.lyricsToggled()
                    }
                }
            }
        }
    }
}
