import QtQuick
import Quickshell
import qs.Core
import qs.Components.Bar

MatusBarWidget {
    id: root

    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")

    SystemClock {
        id: systemClock

        precision: SystemClock.Hours
    }

    Text {
        text: root.dateString
        color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
    }
}
