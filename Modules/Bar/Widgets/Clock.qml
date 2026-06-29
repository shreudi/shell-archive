import qs.Components.Bar
import qs.Core
import QtQuick
import Quickshell

MatusBarWidget {
    id: root

    readonly property string timeString: Qt.formatTime(systemClock.date, "h:mm ap")

    SystemClock {
        id: systemClock

        precision: SystemClock.Seconds
    }

    Text {
        text: root.timeString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightMedium
    }
}
