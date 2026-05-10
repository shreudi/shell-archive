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

        Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: {
                timeProc.running = true;
                fullTimeProc.running = true;
            }
        }

    }

    MatusTooltip {
        text: root.fullTimeString
    }

}
