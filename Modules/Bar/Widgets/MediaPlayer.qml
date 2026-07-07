import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarPillWidget {
    id: root

    readonly property var player: MatusMprisService.activePlayer
    readonly property bool hasPlayer: root.player !== null

    onClicked: MatusOverlays.toggleMediaPlayer()

    // Music state icon — music_note when playing, music_off when idle/no player.
    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theming.fontSizeNormal
        text: root.hasPlayer && root.player.isPlaying ? "music_note" : "music_off"
        color: root.hasPlayer && root.player.isPlaying ? (MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // Track title — dimmed empty state when nothing is playing.
    Text {
        id: titleDisplay

        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(140 * Theming.paddingMultiplier)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        color: root.hasPlayer ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        elide: Text.ElideRight
        text: root.hasPlayer ? (root.player.trackTitle || "No Track") : "No media playing"

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // Playback controls — only visible when a player is available.
    // Inner MouseAreas consume click events to prevent the pill toggle from firing.
    RowLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 0
        visible: root.hasPlayer

        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillHeight: true
            // Tighter footprint — icon font bounding boxes add invisible padding that compounds at larger sizes.
            Layout.preferredWidth: Math.round(font.pixelSize * 0.9)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: Theming.fontSizeLarger
            text: "skip_previous"
            color: prevMa.containsMouse ? Theming.secondary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            visible: root.hasPlayer && root.player.canGoPrevious

            MouseArea {
                id: prevMa

                anchors.fill: parent
                anchors.margins: -2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MatusMprisService.previousOrRewind()
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        // Play / pause — primary action.
        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(font.pixelSize * 0.9)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: Theming.fontSizeLarger
            text: root.hasPlayer && root.player.isPlaying ? "pause" : "play_arrow"
            color: playMa.containsMouse ? Theming.secondary : (root.hasPlayer && root.player.isPlaying ? (MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary))

            MouseArea {
                id: playMa

                anchors.fill: parent
                anchors.margins: -2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.player)
                        root.player.togglePlaying();
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        MatusIcon {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(font.pixelSize * 0.9)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: Theming.fontSizeLarger
            text: "skip_next"
            color: nextMa.containsMouse ? Theming.secondary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            visible: root.hasPlayer && root.player.canGoNext

            MouseArea {
                id: nextMa

                anchors.fill: parent
                anchors.margins: -2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.player)
                        root.player.next();
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }
    }
}
