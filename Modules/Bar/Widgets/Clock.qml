import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Components
import qs.Core

MatusBarWidget {
    id: root

    property string timeString: "--:--"
    property string fullTimeString: "--:--:--"
    property string timezoneString: "--"

    Text {
        id: clockText

        text: root.timeString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true

        Process {
            id: clockStream

            command: ["sh", "-c", "while true; do date '+%H:%M:%S'; sleep 1; done"]
            running: true
            onExited: (code, status) => {
                return clockRestartTimer.start();
            }

            stdout: SplitParser {
                onRead: (data) => {
                    var t = data.trim();
                    if (t.length === 8) {
                        root.fullTimeString = t;
                        root.timeString = t.substring(0, 5);
                    }
                }
            }

        }

        Process {
            id: tzStream

            command: ["sh", "-c", "while true; do date '+%Z'; sleep 3600; done"]
            running: true
            onExited: (code, status) => {
                return tzRestartTimer.start();
            }

            stdout: SplitParser {
                onRead: (data) => {
                    var t = data.trim();
                    if (t)
                        root.timezoneString = t;

                }
            }

        }

        Timer {
            id: clockRestartTimer

            interval: 2000
            onTriggered: clockStream.running = true
        }

        Timer {
            id: tzRestartTimer

            interval: 5000
            onTriggered: tzStream.running = true
        }

    }

    tooltipContent: Component {
        ColumnLayout {
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    text: "schedule"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Local Time"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

            }

            Text {
                text: root.fullTimeString
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.bold: true
            }

            Text {
                text: root.timezoneString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

        }

    }

}
