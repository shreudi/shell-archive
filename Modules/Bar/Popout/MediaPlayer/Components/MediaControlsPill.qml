pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Shapes

// M3 Expressive media control pill shared by the Media popout and the
// Dashboard music deck: shuffle / previous / play-pause / next / repeat /
// lyrics shape-morph buttons bound to an MPRIS player. Play/pause morphs
// Square (paused) ↔ SoftBurst (playing) with a Cookie-style spring rotation
// leap on toggle. Skip buttons (Circle) morph Square on press; shuffle/repeat
// (Square) morph Circle on press. Morphs use the M3Shapes plugin's built-in
// M3 morph (skips at the 350ms default; shuffle/repeat/lyrics pinned to
// durationShort4). Sizing and pill chrome are overridable per surface;
// the lyrics button shape and action are caller-defined.
Rectangle {
    id: root

    // --- Public API ---
    property var player: null
    property bool revealActive: false
    property bool lyricsActive: false
    property var lyricsShape: MaterialShape.Shape.Cookie6Sided
    property real buttonSize: 60 * Theming.paddingMultiplier
    property real buttonSpacing: Math.round(-10 * Theming.spacingMultiplier)
    // PlayPauseButton sizing passthrough (base values are padding-scaled internally)
    property real pausedBaseSize: 65
    property real playingBaseSize: 100
    property real playPauseIconSize: Theming.iconSizeLg

    // --- Signals ---
    // Emitted by the lyrics toggle button; each surface wires its own action
    signal lyricsToggled

    radius: height / 2
    implicitWidth: controlsRow.implicitWidth
    implicitHeight: root.buttonSize
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    RowLayout {
        id: controlsRow

        anchors.verticalCenter: parent.verticalCenter
        spacing: root.buttonSpacing

        // Shuffle button
        MediaShapeButton {
            shape: MaterialShape.Shape.Square
            pressedShape: MaterialShape.Shape.Circle
            iconName: "shuffle"
            buttonSize: root.buttonSize
            iconSize: Theming.iconSizeMd
            active: root.player ? root.player.shuffle : false
            visible: root.player ? root.player.shuffleSupported : false
            pressedRevertInterval: MatusMotion.durationShort4
            morphDuration: MatusMotion.durationShort4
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
            buttonSize: root.buttonSize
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
            revealActive: root.revealActive
            pausedBaseSize: root.pausedBaseSize
            playingBaseSize: root.playingBaseSize
            iconSize: root.playPauseIconSize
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
            buttonSize: root.buttonSize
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
            buttonSize: root.buttonSize
            iconSize: Theming.iconSizeMd
            active: root.player ? root.player.loopState !== MprisLoopState.None : false
            visible: root.player ? root.player.loopSupported : false
            pressedRevertInterval: MatusMotion.durationShort4
            morphDuration: MatusMotion.durationShort4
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

        // Lyrics toggle button
        MediaShapeButton {
            shape: root.lyricsShape
            pressedShape: MaterialShape.Shape.Circle
            iconName: "lyrics"
            buttonSize: root.buttonSize
            iconSize: Theming.iconSizeMd
            active: root.lyricsActive
            pressedRevertInterval: MatusMotion.durationShort4
            morphDuration: MatusMotion.durationShort4
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.lyricsToggled()
        }
    }
}
