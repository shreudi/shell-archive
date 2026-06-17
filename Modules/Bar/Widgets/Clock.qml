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

                MatusTooltipIcon {
                    icon: "schedule"
                }

                MatusTooltipText {
                    text: "Local Time"
                }
            }

            MatusTooltipText {
                text: root.fullTimeString
                bold: true
            }

            MatusTooltipText {
                text: root.timezoneString
                secondary: true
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
            font.weight: Theming.fontWeightMedium
        }
    }
}
