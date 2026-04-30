pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Common
import qs.Services

Singleton {
    id: root

    readonly property list<MprisPlayer> availablePlayers: Mpris.players.values
    property MprisPlayer activePlayer: null

    readonly property string trackTitle: activePlayer?.trackTitle ?? ""
    readonly property string trackArtist: activePlayer?.trackArtist ?? ""
    readonly property string trackArtUrl: activePlayer?.trackArtUrl ?? ""
    readonly property bool isPlaying: activePlayer?.playbackState === MprisPlaybackState.Playing
    readonly property real position: activePlayer?.position ?? 0
    readonly property real length: activePlayer?.length ?? 0
    readonly property bool canControl: activePlayer?.canControl ?? false
    readonly property bool canPlay: activePlayer?.canPlay ?? false
    readonly property bool canPause: activePlayer?.canPause ?? false
    readonly property bool canGoNext: activePlayer?.canGoNext ?? false
    readonly property bool canGoPrevious: activePlayer?.canGoPrevious ?? false
    readonly property bool canSeek: activePlayer?.canSeek ?? false
    readonly property string identity: activePlayer?.identity ?? ""

    onAvailablePlayersChanged: _resolveActivePlayer()
    Component.onCompleted: _resolveActivePlayer()

    Instantiator {
        model: root.availablePlayers
        delegate: Connections {
            required property MprisPlayer modelData
            target: modelData
            function onIsPlayingChanged() {
                if (modelData.isPlaying)
                    root._resolveActivePlayer()
            }
        }
    }

    function _resolveActivePlayer() {
        const playing = availablePlayers.find(p => p.isPlaying)
        if (playing) {
            activePlayer = playing
            _persistIdentity(playing.identity)
            return
        }
        if (activePlayer && availablePlayers.indexOf(activePlayer) >= 0)
            return
        const savedId = SessionData.lastPlayerIdentity
        if (savedId) {
            const match = availablePlayers.find(p => p.identity === savedId)
            if (match) {
                activePlayer = match
                return
            }
        }
        activePlayer = availablePlayers.find(p => p.canControl && p.canPlay) ?? null
        if (activePlayer)
            _persistIdentity(activePlayer.identity)
    }

    function setActivePlayer(player) {
        activePlayer = player
        if (player)
            _persistIdentity(player.identity)
    }

    function _persistIdentity(identity) {
        if (identity && SessionData.lastPlayerIdentity !== identity)
            SessionData.set("lastPlayerIdentity", identity)
    }

    Timer {
        interval: 1000
        running: root.activePlayer?.playbackState === MprisPlaybackState.Playing
        repeat: true
        onTriggered: {
            if (root.activePlayer)
                root.activePlayer.positionChanged()
        }
    }

    function play() { if (activePlayer) activePlayer.play() }
    function pause() { if (activePlayer) activePlayer.pause() }
    function togglePlaying() { if (activePlayer) activePlayer.togglePlaying() }
    function next() { if (activePlayer?.canGoNext) activePlayer.next() }
    function previous() { if (activePlayer?.canGoPrevious) activePlayer.previous() }

    function previousOrRewind() {
        if (!activePlayer) return
        if (activePlayer.position > 8 && activePlayer.canSeek)
            activePlayer.position = 0
        else if (activePlayer.canGoPrevious)
            activePlayer.previous()
    }
}
