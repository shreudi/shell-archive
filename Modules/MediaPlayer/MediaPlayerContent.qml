pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Sliders
import qs.Components.Visual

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
                variant: MatusWaveSlider.Variant.L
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

        RowLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theming.spacing
            height: Theming.iconCircleSize * 1.50 + 10

            MatusIconButton {
                iconName: "shuffle"
                active: root._player && root._player.shuffle
                buttonSize: Theming.iconCircleSize * 0.85
                iconSize: Theming.iconSizeSm
                flat: true
                visible: root._player && root._player.shuffleSupported
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root._player)
                        root._player.shuffle = !root._player.shuffle;
                }
            }

            MatusIconButton {
                iconName: "skip_previous"
                buttonSize: Theming.iconCircleSize * 1.50
                iconSize: Theming.iconSizeSm
                active: true
                Layout.alignment: Qt.AlignVCenter
                onClicked: MatusMprisService.previousOrRewind()
            }

            MatusIconButton {
                iconName: root._player && root._player.isPlaying ? "pause" : "play_arrow"
                variant: MatusIconButton.Variant.Filled
                buttonSize: root._player && root._player.isPlaying ? Theming.iconCircleSize * 1.50 + 10 : Theming.iconCircleSize * 1.50
                height: width
                iconSize: Theming.iconSizeLg
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root._player)
                        root._player.togglePlaying();
                }

                Behavior on width {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }

            MatusIconButton {
                iconName: "skip_next"
                buttonSize: Theming.iconCircleSize * 1.50
                iconSize: Theming.iconSizeSm
                active: true
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root._player)
                        root._player.next();
                }
            }

            MatusIconButton {
                iconName: root._player && root._player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                active: root._player && root._player.loopState !== MprisLoopState.None
                buttonSize: Theming.iconCircleSize * 0.85
                iconSize: Theming.iconSizeSm
                flat: true
                visible: root._player && root._player.loopSupported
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
