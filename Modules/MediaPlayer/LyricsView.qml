pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Visual

ListView {
    id: root

    readonly property bool _isPlaying: MatusMprisService.activePlayer ? MatusMprisService.activePlayer.isPlaying : false
    readonly property color _scrimColor: Theming.withAlpha(Theming.surface, MatusConfig.baseTransparency * 0.75)
    readonly property real delegateHeight: Math.max(20, (height - topMargin - bottomMargin - 4 * spacing) / 5)
    // 5-line layout puts line 2's center exactly at view-center when contentY=0
    // (topMargin + 2*(dh+spacing) + dh/2 == height/2 by the delegateHeight formula above).
    // So we only enforce centering from index 2 onward — before that, NoHighlightRange
    // keeps the view pinned at the top while the current-line highlight moves through
    // lines 0 and 1. The mode switch at index 2 needs zero scroll pixels, so no jump.
    readonly property bool _centerCurrent: MatusLyricsService.currentIndex >= 2

    model: MatusLyricsService.model
    preferredHighlightBegin: height / 2 - delegateHeight / 2
    preferredHighlightEnd: height / 2 + delegateHeight / 2
    highlightRangeMode: _centerCurrent ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
    highlightFollowsCurrentItem: true
    highlightMoveDuration: MatusLyricsService.isManualSeeking ? 0 : Theming.plainDurationMedium2
    spacing: Theming.spacing
    topMargin: Theming.spacingLg
    bottomMargin: Theming.spacingLg
    clip: true

    Component.onCompleted: {
        if (model && model.count > 0 && currentIndex >= 0)
            // ponytail: match the active mode so the initial position is consistent with highlightRangeMode
            Qt.callLater(function () {
                positionViewAtIndex(currentIndex, _centerCurrent ? ListView.Center : ListView.Beginning);
            });
    }

    on_IsPlayingChanged: {
        if (_isPlaying && model && model.count > 0)
            Qt.callLater(function () {
                positionViewAtIndex(currentIndex, _centerCurrent ? ListView.Center : ListView.Beginning);
            });
    }

    onModelChanged: {
        if (model && model.count > 0)
            Qt.callLater(function () {
                positionViewAtIndex(currentIndex, _centerCurrent ? ListView.Center : ListView.Beginning);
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
        height: hasContent ? Math.max(root.delegateHeight, lyricText.implicitHeight + Theming.spacing) : 0
        visible: hasContent

        Text {
            id: lyricText

            property real _effectScale: delegateRoot.isCurrent ? 1.0 : 0.0

            text: delegateRoot.lyricLine ? delegateRoot.lyricLine.replace(/\u00A0/g, " ") : ""
            width: parent.width * 0.85
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarge
            renderType: Text.QtRendering // use qt rendering because its being scaled and animated
            scale: delegateRoot.isCurrent ? 1.0 : 0.85
            transformOrigin: Item.Center
            color: delegateRoot.isCurrent ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityScrim)
            font.variableAxes: delegateRoot.isCurrent ? Theming.fontAxesDemiBold : Theming.fontAxesRegular
            layer.enabled: _effectScale > 0.0
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.primary
                shadowOpacity: 0.5 * lyricText._effectScale
                shadowBlur: 0.6 * lyricText._effectScale
                blur: 0.4 * lyricText._effectScale
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }

            Behavior on _effectScale {
                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusLyricsService.jumpTo(delegateRoot.index, delegateRoot.time)
        }
    }

    Binding {
        target: root
        property: "currentIndex"
        value: MatusLyricsService.currentIndex
    }

    // Pinned to root so it doesn't shift if the ListView content area moves
    Column {
        parent: root
        anchors.centerIn: parent
        spacing: Theming.spacingMd
        visible: MatusLyricsService.loading && root.model && root.model.count === 0
        bottomPadding: Theming.spacingLg // some padding so the loading indicator looks centered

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
