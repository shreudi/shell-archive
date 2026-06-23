import QtQuick
import Quickshell
import qs.Core
import qs.Components

MatusBarWidget {
    id: root

    readonly property string timeString: Qt.formatTime(systemClock.date, "hh:mm")

    implicitWidth: Theming.spacing * 6

    SystemClock {
        id: systemClock

        precision: SystemClock.Seconds
    }

    Item {
        width: root.width
        height: clockText.implicitHeight

        Text {
            id: clockText

            anchors.centerIn: parent
            text: root.timeString
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightMedium
        }
    }
}
