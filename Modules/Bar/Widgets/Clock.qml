import QtQuick
import Quickshell
import qs.Core
import qs.Components.Bar

MatusBarWidget {
    id: root

    readonly property string timeString: Qt.formatTime(systemClock.date, "h:mm ap")

    SystemClock {
        id: systemClock

        precision: SystemClock.Seconds
    }

    Text {
        text: root.timeString
        color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
    }
}
