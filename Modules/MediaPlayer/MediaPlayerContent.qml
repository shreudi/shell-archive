pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.MediaPlayer.Components

Item {
    id: root

    readonly property var _player: MatusMprisService.activePlayer
    readonly property string _artUrl: _player ? _player.trackArtUrl : ""
    readonly property bool _lyricsActive: MatusLyricsService.lyricsVisible
    property bool _lyricsExpanding: false

    signal focusRequested

    implicitHeight: contentColumn.implicitHeight
    height: implicitHeight

    on_LyricsActiveChanged: {
        _lyricsExpanding = _lyricsActive;
    }

    // Content Column: holds all media player UI elements
    // Previously: anchors.fill: parent with margins created contentColumn.height < contentColumn.implicitHeight by 2*panelPadding
    // This caused children to extend beyond the Column's bounds, leading to the connected button overflowing
    // Now: contentColumn fills the full parent, outer padding is handled by contentInner in MediaPlayer.qml
    Column {
        id: contentColumn

        width: parent.width
        spacing: Theming.spacingMd

        RowLayout {
            width: parent.width
            spacing: Theming.spacingLg

            Rectangle {
                id: albumArt

                Layout.preferredWidth: 120 * Theming.paddingMultiplier
                Layout.preferredHeight: 120 * Theming.paddingMultiplier
                radius: Theming.radiusLg
                color: Theming.surfaceContainerHigh
                clip: true

                MatusIcon {
                    anchors.centerIn: parent
                    text: "music_note"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeXXl
                    visible: artImg.status !== Image.Ready
                }

                Image {
                    id: artImg

                    anchors.fill: parent
                    source: root._artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Text {
                    text: root._player ? (root._player.trackTitle || "Unknown Track") : "No Player"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeLarger
                    font.variableAxes: Theming.fontAxesDemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                }

                Text {
                    text: root._player ? (root._player.trackArtist || "Unknown Artist") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text.length > 0
                }

                Text {
                    text: root._player ? (root._player.trackAlbum || "") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text.length > 0
                }
            }
        }

        Column {
            width: parent.width
            spacing: Theming.spacingSm

            MatusWaveSlider {
                width: parent.width
                value: root._player ? root._player.position : 0
                from: 0
                to: root._player && root._player.lengthSupported ? Math.max(0.1, root._player.length) : 0.1
                isPlaying: root._player ? root._player.isPlaying : false
                seekEnabled: root._player ? root._player.canSeek && root._player.positionSupported : false
                onSeekRequested: function (pos) {
                    if (root._player && root._player.canSeek && root._player.positionSupported)
                        root._player.position = pos;
                }
            }

            Row {
                width: parent.width

                Text {
                    width: parent.width / 2
                    text: MatusMprisService.lengthStr(root._player ? root._player.position : 0)
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                }

                Text {
                    width: parent.width / 2
                    text: MatusMprisService.lengthStr(root._player && root._player.lengthSupported ? root._player.length : 0)
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    horizontalAlignment: Text.AlignRight
                }
            }
        }

        // Media control bar: surfaceContainerHigh pill with MaterialShape buttons.
        // Play/pause morphs Square (paused) ↔ SoftBurst (playing) with a Cookie-style
        // spring rotation leap on toggle. Skip buttons (Circle) morph Square on press.
        // Shuffle/Repeat (Square) morph Circle on press, and grow to a bigger size with
        // a faster transition. All morphs use ShapeCanvas's built-in 350ms M3 morph.
        Item {
            id: controlsContainer

            readonly property real _skipSize: 60 * Theming.paddingMultiplier
            readonly property real _pillHeight: 65 * Theming.paddingMultiplier
            readonly property real _spacing: -10

            anchors.horizontalCenter: parent.horizontalCenter
            width: controlsRow.implicitWidth
            height: 80 * Theming.paddingMultiplier

            // Pill background: primaryContainer, vertically centered, spans control row
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: controlsContainer._pillHeight
                radius: height / 2
                color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency + 0.1)
            }

            RowLayout {
                id: controlsRow

                anchors.centerIn: parent
                spacing: controlsContainer._spacing

                // Shuffle (Square) — hidden when player doesn't support shuffle
                MediaShapeButton {
                    shape: MaterialShape.Shape.Square
                    pressedShape: MaterialShape.Shape.Circle
                    iconName: "shuffle"
                    buttonSize: controlsContainer._skipSize
                    iconSize: Theming.iconSizeMd
                    active: root._player ? root._player.shuffle : false
                    visible: root._player ? root._player.shuffleSupported : false
                    pressedRevertInterval: 200
                    morphDuration: 200
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: {
                        if (root._player)
                            root._player.shuffle = !root._player.shuffle;
                    }
                }

                // Skip previous (Circle) — morphs to Square on press
                MediaShapeButton {
                    shape: MaterialShape.Shape.Circle
                    pressedShape: MaterialShape.Shape.Square
                    iconName: "skip_previous"
                    buttonSize: controlsContainer._skipSize
                    iconSize: Theming.iconSizeMd
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: MatusMprisService.previousOrRewind()
                }

                // Play / Pause — Square when paused, SoftBurst when playing.
                // Shape morphs with a Cookie-style spring rotation leap on every toggle.
                // Size remains constant to prevent layout shifts.
                MediaShapeButton {
                    shape: root._player && root._player.isPlaying ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Square
                    iconName: root._player && root._player.isPlaying ? "pause" : "play_arrow"
                    buttonSize: 80 * Theming.paddingMultiplier
                    iconSize: Theming.iconSizeLg
                    active: root._player ? root._player.isPlaying : false
                    playTransition: true
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: {
                        if (root._player)
                            root._player.togglePlaying();
                    }
                }

                // Skip next (Circle) — morphs to Square on press
                MediaShapeButton {
                    shape: MaterialShape.Shape.Circle
                    pressedShape: MaterialShape.Shape.Square
                    iconName: "skip_next"
                    buttonSize: controlsContainer._skipSize
                    iconSize: Theming.iconSizeMd
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: {
                        if (root._player)
                            root._player.next();
                    }
                }

                // Repeat (Square) — hidden when player doesn't support loop
                MediaShapeButton {
                    shape: MaterialShape.Shape.Square
                    pressedShape: MaterialShape.Shape.Circle
                    iconName: root._player && root._player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                    buttonSize: controlsContainer._skipSize
                    iconSize: Theming.iconSizeMd
                    active: root._player ? root._player.loopState !== MprisLoopState.None : false
                    visible: root._player ? root._player.loopSupported : false
                    pressedRevertInterval: 200
                    morphDuration: 200
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: {
                        if (root._player) {
                            if (root._player.loopState === MprisLoopState.None)
                                root._player.loopState = MprisLoopState.Playlist;
                            else if (root._player.loopState === MprisLoopState.Playlist)
                                root._player.loopState = MprisLoopState.Track;
                            else
                                root._player.loopState = MprisLoopState.None;
                        }
                    }
                }
            }
        }

        // Player selector row with lyrics toggle
        RowLayout {
            width: parent.width
            spacing: Theming.spacingSm

            MatusIcon {
                text: "music_note"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: {
                    if (MatusMprisService.availablePlayers.length === 0)
                        return ["No Player"];

                    var players = [];
                    for (var i = 0; i < MatusMprisService.availablePlayers.length; i++)
                        players.push(MatusMprisService.availablePlayers[i].identity || "Player " + i);

                    return players;
                }
                currentIndex: {
                    if (!root._player)
                        return 0;

                    var idx = MatusMprisService.availablePlayers.indexOf(root._player);
                    return idx >= 0 ? idx : 0;
                }
                onSelected: function (index) {
                    if (index >= 0 && index < MatusMprisService.availablePlayers.length) {
                        var clickedPlayer = MatusMprisService.availablePlayers[index];
                        if (clickedPlayer === root._player) {
                            clickedPlayer.raise();
                            root.focusRequested();
                        } else {
                            MatusMprisService.setActivePlayer(clickedPlayer);
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            MatusButton {
                iconName: "lyrics"
                text: root._lyricsActive ? "Hide lyrics" : "Show lyrics"
                active: root._lyricsActive
                buttonHeight: Theming.rowHeightSlim
                Layout.preferredWidth: contentWidth
                Layout.alignment: Qt.AlignVCenter
                onClicked: MatusLyricsService.toggleVisibility()
            }

            MatusResetButton {
                isModified: true
                showCursor: true
                iconName: "sync"
                spinning: MatusLyricsService.loading
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (!root._lyricsActive)
                        MatusLyricsService.toggleVisibility();

                    MatusLyricsService.loadLyrics();
                }
            }
        }

        // Wrap lyricsHost and bottom spacer in an Item with implicitHeight tracking
        // childrenRect to prevent a 12px layout jump during collapse when lyricsHost
        // becomes visible: false. The implicitHeight override is critical so the
        // outer MediaPlayer window height grows as the lyrics expand.
        Item {
            width: parent.width
            height: childrenRect.height
            implicitHeight: childrenRect.height

            Column {
                width: parent.width
                spacing: 0

                MatusDetailHost {
                    id: lyricsHost

                    width: parent.width
                    section: "lyrics"
                    expandedSection: root._lyricsActive ? "lyrics" : ""
                    detailHeight: 220 * Theming.paddingMultiplier
                    source: Qt.resolvedUrl("LyricsView.qml")
                }

                // Bottom spacer: adds 1px margin at the bottom of the panel
                // Prevents the last pixel of content from being clipped by the contentRect edge
                // Without this, items like the connected button row can be partially cut off
                Item {
                    width: parent.width
                    height: 1
                }
            }
        }
    }
}
