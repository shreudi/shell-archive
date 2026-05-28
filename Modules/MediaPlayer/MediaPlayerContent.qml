pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    readonly property var _player: MatusMprisService.activePlayer
    readonly property string _artUrl: _player ? _player.trackArtUrl : ""

    // Height chain: implicitHeight flows up to MediaPlayer.qml's contentRect
    // contentColumn.implicitHeight = sum of all children heights + spacing between them
    // This implicitHeight is used by the outer panel to size the visible rectangle
    implicitHeight: contentColumn.implicitHeight
    height: implicitHeight

    // Content Column: holds all media player UI elements
    // Previously: anchors.fill: parent with margins created contentColumn.height < contentColumn.implicitHeight by 2*panelPadding
    // This caused children to extend beyond the Column's bounds, leading to the connected button overflowing
    // Now: contentColumn fills the full parent, outer padding is handled by contentInner in MediaPlayer.qml
    Column {
        id: contentColumn

        anchors.fill: parent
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

                Text {
                    anchors.centerIn: parent
                    text: "music_note"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeXl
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
                    font.pixelSize: Theming.fontSizeMd
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                }

                Text {
                    text: root._player ? (root._player.trackArtist || "Unknown Artist") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSize
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text.length > 0
                }

                Text {
                    text: root._player ? (root._player.trackAlbum || "") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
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
                onSeekRequested: function(pos) {
                    if (root._player && root._player.canSeek && root._player.positionSupported)
                        root._player.position = pos

                }
            }

            Row {
                width: parent.width

                Text {
                    width: parent.width / 2
                    text: MatusMprisService.lengthStr(root._player ? root._player.position : 0)
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

                Text {
                    width: parent.width / 2
                    text: MatusMprisService.lengthStr(root._player && root._player.lengthSupported ? root._player.length : 0)
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    horizontalAlignment: Text.AlignRight
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theming.spacing

            MatusIconButton {
                iconName: "shuffle"
                active: root._player && root._player.shuffle
                buttonSize: Theming.iconCircleSize * 0.85
                iconSize: Theming.iconSizeSm
                visible: root._player && root._player.shuffleSupported
                onClicked: {
                    if (root._player)
                        root._player.shuffle = !root._player.shuffle

                }
            }

            MatusIconButton {
                iconName: "skip_previous"
                buttonSize: Theming.iconCircleSize * 0.85
                iconSize: Theming.iconSizeSm
                onClicked: MatusMprisService.previousOrRewind()
            }

            Rectangle {
                width: Theming.iconCircleSize * 1.50
                height: width
                radius: width / 2
                color: Theming.primary

                Text {
                    anchors.centerIn: parent
                    text: root._player && root._player.isPlaying ? "pause" : "play_arrow"
                    color: Theming.primaryOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeLg
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root._player)
                            root._player.togglePlaying()

                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                    }
                }
            }

            MatusIconButton {
                iconName: "skip_next"
                buttonSize: Theming.iconCircleSize * 0.85
                iconSize: Theming.iconSizeSm
                onClicked: {
                    if (root._player)
                        root._player.next()

                }
            }

            MatusIconButton {
                iconName: root._player && root._player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                active: root._player && root._player.loopState !== MprisLoopState.None
                buttonSize: Theming.iconCircleSize * 0.85
                iconSize: Theming.iconSizeSm
                visible: root._player && root._player.loopSupported
                onClicked: {
                    if (root._player) {
                        if (root._player.loopState === MprisLoopState.None)
                            root._player.loopState = MprisLoopState.Playlist
                        else if (root._player.loopState === MprisLoopState.Playlist)
                            root._player.loopState = MprisLoopState.Track
                        else
                            root._player.loopState = MprisLoopState.None
                    }
                }
            }
        }

        // Player selector row: shown when multiple MPRIS players are available
        // This was the row that overflowed when lyrics were hidden due to the double-padding height mismatch
        Row {
            width: parent.width
            spacing: Theming.spacingSm
            visible: MatusMprisService.availablePlayers.length > 1

            Text {
                text: "music_note"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                anchors.verticalCenter: parent.verticalCenter
            }

            MatusConnectedButton {
                model: {
                    var players = []
                    for (var i = 0; i < MatusMprisService.availablePlayers.length; i++)
                        players.push(MatusMprisService.availablePlayers[i].identity || "Player " + i)

                    return players
                }
                currentIndex: {
                    if (!root._player)
                        return 0

                    var idx = MatusMprisService.availablePlayers.indexOf(root._player)
                    return idx >= 0 ? idx : 0
                }
                onSelected: function(index) {
                    if (index >= 0 && index < MatusMprisService.availablePlayers.length)
                        MatusMprisService.setActivePlayer(MatusMprisService.availablePlayers[index])

                }
            }
        }

        // Lyrics toggle row: shown when lyrics are available for the current track
        Row {
            width: parent.width
            spacing: Theming.spacingSm
            visible: MatusLyricsService.model.count > 0

            MatusIconButton {
                iconName: "lyrics"
                active: MatusLyricsService.lyricsVisible
                buttonSize: Theming.iconCircleSize * 0.75
                iconSize: Theming.iconSizeSm
                onClicked: MatusLyricsService.toggleVisibility()
            }

            Text {
                text: MatusLyricsService.lyricsVisible ? "Lyrics visible" : "Show lyrics"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Lyrics view: scrollable list of lyrics, animates height when toggled
        // Height is 0 when hidden, 180 * paddingMultiplier when visible
        // Behavior animates height changes using fast effects curve (no overshoot on collapse)
        // The visible property tracks height > 0 to avoid rendering empty views
        LyricsView {
            width: parent.width
            height: MatusLyricsService.lyricsVisible && MatusLyricsService.model.count > 0 ? 180 * Theming.paddingMultiplier : 0
            visible: height > 0
            clip: true

            Behavior on height {
                NumberAnimation {
                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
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