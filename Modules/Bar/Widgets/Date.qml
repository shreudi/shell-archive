import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Components
import qs.Core

MouseArea {
    id: root

    property string dateString: "--- -- ----"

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

        Timer {
            interval: 60000
            running: true
            repeat: true
            onTriggered: dateProc.running = true
        }

    }

    MatusTooltip {
        text: Qt.formatDate(new Date(), "dddd, MMMM d, yyyy")
    }

}
