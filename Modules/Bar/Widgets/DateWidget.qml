import qs.Components.Bar
import qs.Core
import QtQuick
import Quickshell

MatusBarWidget {
    id: root

    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")

    SystemClock {
        id: systemClock

        precision: SystemClock.Hours
    }

    Text {
        text: root.dateString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightMedium
    }
}
