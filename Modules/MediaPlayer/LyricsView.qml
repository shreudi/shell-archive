pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual

ListView {
    id: root

    readonly property bool _isPlaying: MatusMprisService.activePlayer ? MatusMprisService.activePlayer.isPlaying : false
    readonly property real delegateHeight: 28 * Theming.paddingMultiplier
    readonly property color _scrimColor: Theming.withAlpha(Theming.surface, MatusConfig.baseTransparency * 0.75)

    model: MatusLyricsService.model
    currentIndex: MatusLyricsService.currentIndex
    preferredHighlightBegin: height / 2 - delegateHeight / 2
    preferredHighlightEnd: height / 2 + delegateHeight / 2
    highlightRangeMode: ListView.ApplyBounds
    highlightFollowsCurrentItem: true
    highlightMoveDuration: MatusLyricsService.isManualSeeking ? 0 : Theming.plainDurationMedium2
    spacing: Theming.spacingSm

    Component.onCompleted: {
        if (model && model.count > 0 && currentIndex >= 0)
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
        height: hasContent ? root.delegateHeight : 0
        visible: hasContent

        Text {
            id: lyricText

            text: delegateRoot.lyricLine ? delegateRoot.lyricLine.replace(/\u00A0/g, " ") : ""
            width: parent.width * 0.85
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            maximumLineCount: 1
            elide: Text.ElideRight
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal

            color: delegateRoot.isCurrent ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityScrim)
            font.variableAxes: delegateRoot.isCurrent ? Theming.fontAxesDemiBold : Theming.fontAxesRegular

            Behavior on color {
                ColorAnimation {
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

    // Pinned to root so it doesn't shift if the ListView content area moves
    Column {
        parent: root
        anchors.centerIn: parent
        spacing: Theming.spacingMd
        visible: MatusLyricsService.loading && root.model && root.model.count === 0

        MaterialLoadingIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitSize: 120
            loading: MatusLyricsService.loading
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Loading Lyrics..."
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarge
        }
    }

    Text {
        parent: root
        anchors.centerIn: parent
        text: "Nothing playing"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        visible: !MatusLyricsService.hasPlayer
    }

    Text {
        parent: root
        anchors.centerIn: parent
        text: "No lyrics found :("
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        visible: MatusLyricsService.hasPlayer && !MatusLyricsService.loading && root.model && root.model.count === 0
    }

    // Edge fade scrims — disabled: album art backdrop makes any solid-color scrim
    // show a visible band. Revisit if the lyrics ever sit on a flat background.
    // _scrimColor (line 13) is kept so this can be re-enabled as-is.
    /*
    Rectangle {
        parent: root
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 40 * Theming.paddingMultiplier
        z: 1
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root._scrimColor
            }
            GradientStop {
                position: 1.0
                color: "transparent"
            }
        }
    }

    Rectangle {
        parent: root
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 40 * Theming.paddingMultiplier
        z: 1
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "transparent"
            }
            GradientStop {
                position: 1.0
                color: root._scrimColor
            }
        }
    }
    */
}
