import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarPillWidget {
    id: root

    readonly property var player: MatusMprisService.activePlayer
    readonly property bool hasPlayer: root.player !== null
    readonly property bool hasTrack: root.hasPlayer && (root.player.trackTitle || root.player.trackArtist)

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

    // Empty state — shown when no player or no track metadata.
    // Plain Text (not StyledText): rich/styled text captures hover events and breaks the pill hover.
    Text {
        Layout.alignment: Qt.AlignVCenter
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        text: "No media playing"
        visible: !root.hasTrack
    }

    // Track title
    Text {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        color: Theming.surfaceOn
        elide: Text.ElideRight
        text: root.hasTrack ? (root.player.trackTitle || "") : ""
        visible: root.hasTrack && root.player.trackTitle
    }

    // Bold dot separator between title and artist.
    Text {
        Layout.alignment: Qt.AlignVCenter
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.weight: Font.Black
        color: Theming.surfaceOn
        text: "· "
        visible: root.hasTrack && root.player.trackTitle && root.player.trackArtist
    }

    // Artist
    Text {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        color: Theming.surfaceOn
        elide: Text.ElideRight
        text: root.hasTrack ? (root.player.trackArtist || "") : ""
        visible: root.hasTrack && root.player.trackArtist
    }
}
