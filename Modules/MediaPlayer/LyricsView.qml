pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Visual

ListView {
    id: root

    readonly property bool _isPlaying: MatusMprisService.activePlayer ? MatusMprisService.activePlayer.isPlaying : false
    readonly property real delegateHeight: 28 * Theming.paddingMultiplier

    model: MatusLyricsService.model
    currentIndex: MatusLyricsService.currentIndex
    preferredHighlightBegin: height / 2 - delegateHeight / 2
    preferredHighlightEnd: height / 2 + delegateHeight / 2
    highlightRangeMode: ListView.StrictlyEnforceRange
    highlightFollowsCurrentItem: true
    highlightMoveDuration: MatusLyricsService.isManualSeeking ? 0 : Theming.plainDurationMedium2
    spacing: Theming.spacingSm

    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: maskRect
    }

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

            // Updated to use secondaryContainer for inactive lyrics
            color: delegateRoot.isCurrent ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityScrim)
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
        text: "No lyrics found :("
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        visible: !MatusLyricsService.loading && root.model && root.model.count === 0
    }

    Rectangle {
        id: maskRect

        // Force this mask to bind to the ListView itself, NOT the scrollable contentItem
        parent: root
        width: root.width
        height: root.height
        visible: false
        layer.enabled: true

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "transparent"
            }
            GradientStop {
                position: 0.15
                color: "black" // MultiEffect uses the alpha channel; black is fully opaque
            }
            GradientStop {
                position: 0.85
                color: "black"
            }
            GradientStop {
                position: 1.0
                color: "transparent"
            }
        }
    }
}
