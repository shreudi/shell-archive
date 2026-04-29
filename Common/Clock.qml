pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string timeString: "--:--"
    property string dateString: "--- -- ----"
    property string dateTimeString: ""
    property int hour: 0
    property int minute: 0
    property int second: 0

    Process {
        id: dateProc
        command: ["date", "+%H:%M"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.timeString = this.text.trim()
        }
    }

    Process {
        id: dateFullProc
        command: ["date", "+%a, %b %d %Y"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.dateString = this.text.trim()
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            dateProc.running = true
            dateFullProc.running = true
        }
    }
}
