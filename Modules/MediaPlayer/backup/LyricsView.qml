pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual

ListView {
    id: root

    readonly property bool _isPlaying: MatusMprisService.activePlayer ? MatusMprisService.activePlayer.isPlaying : false

    clip: true
    model: MatusLyricsService.model
    currentIndex: MatusLyricsService.currentIndex
    preferredHighlightBegin: height / 2 - 30
    preferredHighlightEnd: height / 2 + 30
    highlightRangeMode: ListView.ApplyRange
    highlightFollowsCurrentItem: true
    highlightMoveDuration: MatusLyricsService.isManualSeeking ? 0 : Theming.plainDurationMedium2
    spacing: Theming.spacingSm

    Component.onCompleted: {
        if (model && model.count > 0 && currentIndex > 0)
            Qt.callLater(function () {
                positionViewAtIndex(currentIndex, ListView.Center);
            });
    }

    on_IsPlayingChanged: {
        if (_isPlaying && model && model.count > 0)
            Qt.callLater(function () {
                positionViewAtIndex(currentIndex, ListView.Center);
            });
    }

    onModelChanged: {
        if (model && model.count > 0)
            Qt.callLater(function () {
                positionViewAtIndex(currentIndex, ListView.Center);
            });
    }

    delegate: Item {
        id: delegateRoot

        required property string lyricLine
        required property real time
        required property int index
        readonly property bool hasContent: lyricLine && lyricLine.trim().length > 0
        readonly property bool isCurrent: ListView.isCurrentItem

        width: ListView.view.width
        height: hasContent ? (lyricText.contentHeight + Theming.spacing) : 0
        visible: hasContent

        Text {
            id: lyricText

            text: delegateRoot.lyricLine ? delegateRoot.lyricLine.replace(/\u00A0/g, " ") : ""
            width: parent.width * 0.85
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            color: delegateRoot.isCurrent ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.variableAxes: delegateRoot.isCurrent ? Theming.fontAxesDemiBold : Theming.fontAxesRegular

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationMedium2
                }
            }

            Behavior on font.pixelSize {
                NumberAnimation {
                    duration: Theming.plainDurationMedium2
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusLyricsService.jumpTo(delegateRoot.index, delegateRoot.time)
        }
    }

    MaterialLoadingIndicator {
        anchors.centerIn: parent
        implicitSize: 120
        loading: MatusLyricsService.loading
        visible: loading && root.model && root.model.count === 0
    }

    Text {
        anchors.centerIn: parent
        text: "No lyrics found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        horizontalAlignment: Text.AlignHCenter
        visible: !MatusLyricsService.loading && root.model && root.model.count === 0
    }
}
