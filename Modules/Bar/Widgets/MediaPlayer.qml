import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Components
import qs.Core

MatusBarWidget {
    id: root

    property var controlCenter: null
    property var _activePlayer: null
    readonly property bool _isPlaying: !!(_activePlayer && (_activePlayer.isPlaying || _activePlayer.playbackState === "Playing"))
    readonly property string _title: _activePlayer && _activePlayer.trackTitle ? _activePlayer.trackTitle : "No media"
    readonly property string _artist: _activePlayer && _activePlayer.trackArtist ? _activePlayer.trackArtist : "Nothing playing"
    readonly property string _identity: _activePlayer && _activePlayer.identity ? _activePlayer.identity : "Media player"

    implicitWidth: Math.round(Theming.iconCircleSize * 0.8125)
    implicitHeight: implicitWidth

    function _syncPlayer() {
        var model = Mpris.players;
        var count = model ? model.count : 0;
        if (count === 0) {
            _activePlayer = null;
            return;
        }

        var selected = null;
        for (var i = 0; i < count; i++) {
            var player = model.get(i);
            if (player.isPlaying || player.playbackState === "Playing") {
                selected = player;
                break;
            }
        }

        _activePlayer = selected ? selected : model.get(0);
    }

    onClicked: {
        if (!root.controlCenter)
            return;

        if (root.controlCenter.openSection !== undefined)
            root.controlCenter.openSection("mediaPlayer");
        else
            root.controlCenter.toggle();
    }

    Component.onCompleted: _syncPlayer()

    Connections {
        target: Mpris.players
        ignoreUnknownSignals: true
        function onCountChanged() {
            root._syncPlayer();
        }
    }

    Connections {
        target: root._activePlayer
        ignoreUnknownSignals: true
        function onPlaybackStateChanged() {
            root._syncPlayer();
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root._syncPlayer()
    }

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            Text {
                text: root._title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.bold: true
            }

            Text {
                text: root._artist
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

            Text {
                text: root._identity
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

        }

    }

    Rectangle {
        id: iconWrap

        anchors.centerIn: parent
        width: root.implicitWidth
        height: root.implicitHeight
        radius: width / 2
        color: root._isPlaying ? Theming.withAlpha(Theming.primary, 0.18) : Theming.surfaceContainerHighest
        scale: 1

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }

        Text {
            anchors.centerIn: parent
            text: "music_note"
            color: root._isPlaying ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
        }

        SequentialAnimation on scale {
            running: root._isPlaying
            loops: Animation.Infinite
            NumberAnimation {
                to: 1.08
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
            NumberAnimation {
                to: 1.0
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

    }

}
