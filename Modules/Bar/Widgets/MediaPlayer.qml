import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property var mediaPlayer: null
    property var toggleFn: null

    readonly property real s: Theming.paddingMultiplier
    readonly property int padH: Math.round(Theming.spacingMd * s)
    readonly property int padV: Math.round(Theming.spacingSm * s)
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0
    readonly property var _player: MatusMprisService.activePlayer

    implicitWidth: row.implicitWidth + padH * 2
    implicitHeight: row.implicitHeight + padV * 2

    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.surfaceContainerHighest
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, root._stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: bg.radius
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(Theming.spacingSm * root.s)
        z: 1

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: root._player && root._player.isPlaying ? "music_note" : "music_off"
            color: root._player && root._player.isPlaying ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        Text {
            id: titleDisplay

            width: Math.min(implicitWidth, 140 * root.s)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSm
            color: Theming.surfaceOn
            elide: Text.ElideRight

            states: State {
                name: "scrolling"
                when: titleText.implicitWidth > titleDisplay.width

                PropertyChanges {
                    target: titleScrollAnim
                    running: true
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                }
            }

            SequentialAnimation on x {
                id: titleScrollAnim

                loops: Animation.Infinite
                running: false
                paused: running && !ma.containsMouse
                alwaysRunToEnd: true

                PauseAnimation {
                    duration: 2000
                }

                NumberAnimation {
                    from: 0
                    to: -(titleText.implicitWidth - titleDisplay.width)
                    duration: Math.max(500, titleText.implicitWidth * 5)
                    easing.type: Easing.Linear
                }

                PauseAnimation {
                    duration: 2000
                }

                NumberAnimation {
                    from: -(titleText.implicitWidth - titleDisplay.width)
                    to: 0
                    duration: Math.max(500, titleText.implicitWidth * 5)
                    easing.type: Easing.Linear
                }
            }

            Text {
                id: titleText

                text: root._player ? (root._player.trackTitle || "No Track") : "No Player"
                font.family: parent.font.family
                font.pixelSize: parent.font.pixelSize
                color: parent.color
                visible: false
            }
        }

        Row {
            spacing: 0

            Text {
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                text: "skip_previous"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                visible: root._player && root._player.canGoPrevious

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -2
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MatusMprisService.previousOrRewind()
                }
            }

            Text {
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                text: root._player && root._player.isPlaying ? "pause" : "play_arrow"
                color: root._player && root._player.isPlaying ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                visible: root._player

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -2
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root._player)
                            root._player.togglePlaying()

                    }
                }
            }

            Text {
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                text: "skip_next"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                visible: root._player && root._player.canGoNext

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -2
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root._player)
                            root._player.next()

                    }
                }
            }
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            ripple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: root.toggleFn ? root.toggleFn() : (root.mediaPlayer && root.mediaPlayer.toggle())
    }
}
