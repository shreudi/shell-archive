import QtQuick
import Quickshell.Io

Item {
    property alias memUsage: memProc.memUsage

    Process {
        id: memProc

        property int memUsage: 0

        command: ["sh", "-c", "free | grep Mem"]
        Component.onCompleted: running = true

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                var parts = data.trim().split(/\s+/);
                var total = parseInt(parts[1]) || 1;
                var used = parseInt(parts[2]) || 0;
                memProc.memUsage = Math.round(100 * used / total);
            }
        }

    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: memProc.running = true
    }

}
