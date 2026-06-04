import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components

MatusPillBarWidget {
    id: root

    property var mediaPlayer: null
    property var toggleFn: null

    readonly property var _player: MatusMprisService.activePlayer

    onClicked: root.toggleFn ? root.toggleFn() : (root.mediaPlayer && root.mediaPlayer.toggle())

    // ---

    Text {
        Layout.alignment: Qt.AlignVCenter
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

        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(140 * Theming.paddingMultiplier)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSm
        color: Theming.surfaceOn
        elide: Text.ElideRight
        text: root._player ? (root._player.trackTitle || "No Track") : "No Player"
    }

    // Playback controls — inner MouseAreas consume events, preventing pill toggle
    RowLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        Text {
            Layout.alignment: Qt.AlignVCenter
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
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
            Layout.alignment: Qt.AlignVCenter
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: root._player && root._player.isPlaying ? "pause" : "play_arrow"
            color: root._player && root._player.isPlaying ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            visible: root._player

            MouseArea {
                anchors.fill: parent
                anchors.margins: -2
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root._player)
                        root._player.togglePlaying();
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: "skip_next"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            visible: root._player && root._player.canGoNext

            MouseArea {
                anchors.fill: parent
                anchors.margins: -2
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root._player)
                        root._player.next();
                }
            }
        }
    }
}
