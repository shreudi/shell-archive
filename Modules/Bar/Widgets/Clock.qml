import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core

Text {
    id: clock

    property string timeString: "--:--"

    Layout.alignment: Qt.AlignVCenter
    text: timeString
    color: Theming.primary
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSize
    font.bold: true

    Process {
        id: timeProc

        command: ["date", "+%H:%M"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: clock.timeString = this.text.trim()
        }

    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: timeProc.running = true
    }

}
