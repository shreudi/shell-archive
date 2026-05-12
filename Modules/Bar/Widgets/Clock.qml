import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Components
import qs.Core

MouseArea {
    id: root

    property string timeString: "--:--"
    property string fullTimeString: "--:--:--"
    property string timezoneString: "--"

    hoverEnabled: true
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: clockText.implicitWidth
    implicitHeight: clockText.implicitHeight

    Text {
        id: clockText

        text: root.timeString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true

        Process {
            id: timeProc

            command: ["date", "+%H:%M"]
            running: true

            stdout: StdioCollector {
                onStreamFinished: root.timeString = this.text.trim()
            }

        }

        Process {
            id: fullTimeProc

            command: ["date", "+%H:%M:%S"]

            stdout: StdioCollector {
                onStreamFinished: root.fullTimeString = this.text.trim()
            }

        }

        Process {
            id: timezoneProc

            command: ["date", "+%Z"]

            stdout: StdioCollector {
                onStreamFinished: root.timezoneString = this.text.trim()
            }

        }

        Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: {
                timeProc.running = true;
                fullTimeProc.running = true;
                timezoneProc.running = true;
            }
        }

    }

    MatusTooltip {

        contentComponent: Component {
            ColumnLayout {
                spacing: Theming.spacingSm
                opacity: 0
                Component.onCompleted: opacity = 1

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

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }

                }

            }

        }

    }

}
