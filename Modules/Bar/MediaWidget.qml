import QtQuick
import qs.Common
import qs.Widgets
import qs.Services

Item {
    id: root

    property string section: ""
    property var parentScreen: null

    readonly property string trackInfo: {
        const title = MprisService.trackTitle
        const artist = MprisService.trackArtist
        if (title.length === 0 && artist.length === 0) return "No track"
        if (artist.length === 0) return title
        return title + " \u2014 " + artist
    }

    implicitWidth: Math.min(200, row.implicitWidth + Theme.spacingM)
    implicitHeight: Theme.widgetHeight
    clip: true

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        MatusIcon {
            iconName: MprisService.isPlaying ? "pause" : "play_arrow"
            iconSize: 16
            color: Theme.textSecondary
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.trackInfo
            font.family: Theme.defaultFontFamily
            font.pixelSize: Theme.fontSizeBody
            font.weight: Font.Medium
            color: Theme.textSecondary
            elide: Text.ElideRight
            maximumLineCount: 1
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MatusStateLayer {
        anchors.fill: parent
        stateColor: Theme.textPrimary
        cornerRadius: Theme.cornerRadiusSmall
        tooltipText: root.trackInfo
        tooltipSide: "bottom"
        onClicked: MprisService.togglePlaying()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => {
                if (wheel.angleDelta.y > 0)
                    MprisService.next()
                else
                    MprisService.previousOrRewind()
            }
        }
    }
}
