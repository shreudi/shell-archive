import QtQuick
import Quickshell
import qs.Core
import qs.Modules.Bar.Components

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
        font.variableAxes: Theming.fontAxesMedium
    }
}
