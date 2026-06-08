import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components

MatusBarWidget {
    id: root

    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")
    readonly property string fullDateString: Qt.formatDate(systemClock.date, "dddd, MMMM d, yyyy")
    readonly property string weekString: {
        var d = systemClock.date;
        var start = new Date(d.getFullYear(), 0, 1);
        var dayOfYear = Math.floor((d - start) / 8.64e+07) + 1;
        var weekNum = Math.ceil((dayOfYear + start.getDay()) / 7);
        return "W" + weekNum;
    }

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "event"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Today"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Text {
                text: root.fullDateString
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                font.weight: Theming.fontWeightDemiBold
            }

            Text {
                text: root.weekString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
            }
        }
    }

    SystemClock {
        id: systemClock

        precision: SystemClock.Hours
    }

    Text {
        text: root.dateString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }
}
