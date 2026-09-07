pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Background clipboard service: watches for image clipboard changes from
// external applications (browser, discord, image editors) and dispatches a
// notification toast with the copied image preview. Suppresses notifications
// if ScreenSnip recently captured to avoid duplicate toasts.
Item {
    id: root

    // --- Public API ---
    readonly property bool active: watcherProc.running
    readonly property string watcherScript: Qt.resolvedUrl("../scripts/internal/clipwatch.sh").toString().replace(/^file:\/\//, "")

    Component.onCompleted: {
        MatusLogger.log("Clip", "Clipboard image watcher started");
    }

    // Retries watcher process on unexpected exit
    Timer {
        id: retryTimer

        interval: 2000
        onTriggered: {
            if (!watcherProc.running)
                watcherProc.running = true;
        }
    }

    // Long-lived watcher process piping wl-paste image updates to notify-send
    Process {
        id: watcherProc

        running: true
        command: ["bash", root.watcherScript]

        onExited: function (code) {
            MatusLogger.warn("Clip", "Clipboard watcher exited with code " + code + ", restarting...");
            retryTimer.restart();
        }
    }
}
