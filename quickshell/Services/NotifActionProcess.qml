pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// Persistent notify-send client for interactive notifications: -A implies
// --wait, so the process blocks until the notification is closed. An invoked
// action is reported as its key on stdout; a close without an action exits
// silently (actionTriggered never fires). Destroys itself on exit; a watchdog
// reaps clients left waiting on notifications the server never closed (popup
// expiry only hides the card).
Item {
    id: root

    // --- Public API ---
    property alias command: process.command

    signal actionTriggered(string key)
    signal finished // emits exactly once, always before destroy() — do not use .destroyed.connect (undefined on some created objects)

    function finish() {
        root.finished()
        root.destroy()
    }

    Component.onCompleted: process.running = true

    Process {
        id: process

        stdout: SplitParser {
            onRead: data => root.actionTriggered(data.trim())
        }

        onExited: root.finish()
    }

    // Watchdog: popup expiry never closes the notification server-side, so
    // --wait clients would linger forever on un-actioned notifications. The
    // destroy also reaps never-started processes, where onExited never fires.
    Timer {
        interval: 3600000 // 1h — far beyond any realistic action window
        running: true
        onTriggered: {
            process.running = false
            root.finish()
        }
    }
}
