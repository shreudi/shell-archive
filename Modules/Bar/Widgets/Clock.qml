import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components

MatusBarWidget {
    id: root

    readonly property string timeString: Qt.formatTime(systemClock.date, "hh:mm")
    readonly property string fullTimeString: Qt.formatTime(systemClock.date, "hh:mm:ss")
    readonly property string timezoneString: Qt.formatDateTime(systemClock.date, "t")

    implicitWidth: Theming.spacing * 6

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "schedule"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Local Time"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Text {
                text: root.fullTimeString
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                font.weight: Theming.fontWeightDemiBold
            }

            Text {
                text: root.timezoneString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
            }
        }
    }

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
            font.weight: Theming.fontWeightDemiBold
        }
    }
}
