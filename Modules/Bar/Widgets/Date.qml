import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Components
import qs.Core

MouseArea {
    id: root

    property string dateString: "--- -- ----"
    property string fullDateString: "--- ----"
    property string weekString: "--"

    hoverEnabled: true
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: dateText.implicitWidth
    implicitHeight: dateText.implicitHeight

    Text {
        id: dateText

        text: root.dateString
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true

        Process {
            id: dateProc

            command: ["date", "+%a, %b %d"]
            running: true

            stdout: StdioCollector {
                onStreamFinished: root.dateString = this.text.trim()
            }

        }

        Process {
            id: fullDateProc

            command: ["date", "+%A, %B %d, %Y"]
            running: true

            stdout: StdioCollector {
                onStreamFinished: root.fullDateString = this.text.trim()
            }

        }

        Process {
            id: weekProc

            command: ["date", "+W%V"]
            running: true

            stdout: StdioCollector {
                onStreamFinished: root.weekString = this.text.trim()
            }

        }

        Timer {
            interval: 60000
            running: true
            repeat: true
            onTriggered: {
                dateProc.running = true;
                fullDateProc.running = true;
                weekProc.running = true;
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
                        text: "event"
                        color: Theming.primary
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "Today"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }

                }

                Text {
                    text: root.fullDateString
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    font.bold: true
                }

                Text {
                    text: root.weekString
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
