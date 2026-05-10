import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core

Text {
    id: dateLabel

    property string dateString: "--- -- ----"

    Layout.alignment: Qt.AlignVCenter
    text: dateString
    color: Theming.primary
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSize
    font.bold: true

    Process {
        id: dateProc

        command: ["date", "+%a, %b %d"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: dateLabel.dateString = this.text.trim()
        }

    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: dateProc.running = true
    }

}
