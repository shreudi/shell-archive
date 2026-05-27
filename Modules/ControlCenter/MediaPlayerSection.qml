import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Components
import qs.Core

Column {
    id: root

    property var _players: []
    property var activePlayer: null
    property string _activePlayerId: ""
    property bool _seeking: false
    property real _seekValue: 0
    property real _positionValue: 0
    readonly property bool hasPlayers: _players.length > 0
    readonly property real _trackLength: activePlayer && activePlayer.length > 0 ? activePlayer.length : 0
    readonly property bool _isPlaying: !!(activePlayer && (activePlayer.isPlaying || activePlayer.playbackState === "Playing"))
    readonly property int _activeIndex: {
        for (var i = 0; i < _players.length; i++) {
            if (_playerId(_players[i]) === _activePlayerId)
                return i;
        }
        return _players.length > 0 ? 0 : -1;
    }
    readonly property string _title: activePlayer && activePlayer.trackTitle ? activePlayer.trackTitle : "Nothing playing"
    readonly property string _artist: activePlayer && activePlayer.trackArtist ? activePlayer.trackArtist : "Unknown artist"
    readonly property string _identity: activePlayer && activePlayer.identity ? activePlayer.identity : ""

    width: parent.width
    spacing: Theming.spacingSm

    function _playerId(player) {
        if (!player)
            return "";

        if (player.dbusName && player.dbusName !== "")
            return player.dbusName;

        if (player.identity && player.identity !== "")
            return player.identity;

        return "";
    }

    function _rebuildPlayers() {
        var list = [];
        var model = Mpris.players;
        var count = model ? model.count : 0;
        for (var i = 0; i < count; i++)
            list.push(model.get(i));

        _players = list;

        if (list.length === 0) {
            activePlayer = null;
            _activePlayerId = "";
            _positionValue = 0;
            return;
        }

        var preferred = null;
        if (_activePlayerId !== "") {
            for (i = 0; i < list.length; i++) {
                if (_playerId(list[i]) === _activePlayerId) {
                    preferred = list[i];
                    break;
                }
            }
        }

        if (!preferred) {
            for (i = 0; i < list.length; i++) {
                if (list[i].isPlaying || list[i].playbackState === "Playing") {
                    preferred = list[i];
                    break;
                }
            }
        }

        if (!preferred)
            preferred = list[0];

        activePlayer = preferred;
        _activePlayerId = _playerId(preferred);
        if (!_seeking)
            _positionValue = Math.max(0, activePlayer.position || 0);
    }

    function _setActiveByIndex(index) {
        if (index < 0 || index >= _players.length)
            return;

        activePlayer = _players[index];
        _activePlayerId = _playerId(activePlayer);
        _positionValue = Math.max(0, activePlayer.position || 0);
    }

    function _toSeconds(value) {
        if (!value || value <= 0)
            return 0;

        // Quickshell can expose MPRIS times as ms or µs depending on backend.
        return value > 86400000 ? Math.floor(value / 1000000) : Math.floor(value / 1000);
    }

    function _formatDuration(value) {
        var sec = _toSeconds(value);
        var minutes = Math.floor(sec / 60);
        var seconds = sec % 60;
        return minutes + ":" + (seconds < 10 ? "0" : "") + seconds;
    }

    Component.onCompleted: _rebuildPlayers()

    Connections {
        target: Mpris.players
        ignoreUnknownSignals: true
        function onCountChanged() {
            root._rebuildPlayers();
        }
    }

    Connections {
        target: root.activePlayer
        ignoreUnknownSignals: true
        function onPositionChanged() {
            if (!root._seeking)
                root._positionValue = Math.max(0, root.activePlayer.position || 0);
        }
        function onPlaybackStateChanged() {
            root._rebuildPlayers();
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root._rebuildPlayers()
    }

    Rectangle {
        width: parent.width
        radius: Theming.radius
        color: Theming.surfaceContainerHigh
        implicitHeight: noMediaRow.implicitHeight + Theming.spacing * 2
        visible: !root.hasPlayers

        Row {
            id: noMediaRow

            anchors.centerIn: parent
            spacing: Theming.spacingSm

            Text {
                text: "music_note"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSize
            }

            Text {
                text: "No media playing"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
            }

        }

    }

    Column {
        width: parent.width
        spacing: Theming.spacingSm
        visible: root.hasPlayers

        MatusConnectedButton {
            width: parent.width
            visible: root._players.length > 1
            model: root._players.map(function(player, index) {
                return player.identity && player.identity !== "" ? player.identity : "Player " + (index + 1);
            })
            currentIndex: root._activeIndex
            onSelected: function(index) {
                root._setActiveByIndex(index);
            }
        }

        Rectangle {
            width: parent.width
            radius: Theming.radius
            color: Theming.surfaceContainerHigh
            implicitHeight: mediaColumn.implicitHeight + Theming.spacingMd * 2

            Column {
                id: mediaColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.spacingMd
                spacing: Theming.spacingSm

                RowLayout {
                    width: parent.width
                    spacing: Theming.spacing

                    Rectangle {
                        readonly property int _artSize: Math.round(Theming.rowHeightXtall * 1.1)
                        Layout.preferredWidth: _artSize
                        Layout.preferredHeight: _artSize
                        radius: Theming.radiusSm
                        color: Theming.surfaceContainerHighest
                        clip: true

                        Image {
                            id: albumArt

                            anchors.fill: parent
                            source: root.activePlayer && root.activePlayer.trackArtUrl ? root.activePlayer.trackArtUrl : ""
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            fillMode: Image.PreserveAspectCrop
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: albumArt.status !== Image.Ready
                            text: "music_note"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSizeLg
                        }

                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            width: parent.width
                            text: root._title
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSize
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: root._artist
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: root._identity
                            color: Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            font.bold: true
                            elide: Text.ElideRight
                        }

                    }

                }

                MatusSlider {
                    id: progressSlider

                    width: parent.width
                    variant: MatusSlider.Variant.XS
                    from: 0
                    to: Math.max(1, root._trackLength)
                    value: root._seeking ? root._seekValue : Math.min(root._positionValue, to)
                    enabled: !!(root.activePlayer && root.activePlayer.canSeek && root._trackLength > 0)
                    active: root._isPlaying
                    onMoved: root._seekValue = value
                    onPressedChanged: {
                        if (pressed) {
                            root._seeking = true;
                            root._seekValue = value;
                        } else if (root._seeking) {
                            root._seeking = false;
                            if (root.activePlayer && root.activePlayer.canSeek) {
                                var delta = Math.round(root._seekValue - root._positionValue);
                                if (delta !== 0)
                                    root.activePlayer.seek(delta);
                            }
                        }
                    }
                }

                RowLayout {
                    width: parent.width

                    Text {
                        text: root._formatDuration(root._seeking ? root._seekValue : root._positionValue)
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: root._formatDuration(root._trackLength)
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }

                }

                RowLayout {
                    width: parent.width
                    spacing: Theming.spacing

                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "skip_previous"
                        active: root.activePlayer && root.activePlayer.canGoPrevious
                        opacity: root.activePlayer && root.activePlayer.canGoPrevious ? 1 : Theming.opacityDisabled
                        onClicked: {
                            if (root.activePlayer && root.activePlayer.canGoPrevious)
                                root.activePlayer.previous();
                        }
                    }

                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: root._isPlaying ? "pause" : "play_arrow"
                        active: root.activePlayer && (root.activePlayer.canPause || root.activePlayer.canPlay)
                        onClicked: {
                            if (!root.activePlayer)
                                return;
                            root.activePlayer.playPause();
                        }
                    }

                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "skip_next"
                        active: root.activePlayer && root.activePlayer.canGoNext
                        opacity: root.activePlayer && root.activePlayer.canGoNext ? 1 : Theming.opacityDisabled
                        onClicked: {
                            if (root.activePlayer && root.activePlayer.canGoNext)
                                root.activePlayer.next();
                        }
                    }

                    MatusSlider {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        variant: MatusSlider.Variant.XS
                        from: 0
                        to: 100
                        value: root.activePlayer ? Math.round(Math.max(0, Math.min(1, root.activePlayer.volume || 0)) * 100) : 0
                        enabled: !!root.activePlayer
                        iconMode: MatusSlider.IconMode.Inset
                        icon: root.activePlayer && root.activePlayer.volume > 0 ? "volume_up" : "volume_off"
                        active: root.activePlayer && root.activePlayer.volume > 0
                        onMoved: {
                            if (root.activePlayer)
                                root.activePlayer.volume = value / 100;
                        }
                    }

                }

            }

        }

    }

}
