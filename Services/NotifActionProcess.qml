pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// Persistent notify-send client for interactive notifications: -A implies
// --wait, so the process blocks until the notification is closed. An invoked
// action is reported as its key on stdout; a close without an action exits
// silently (actionTriggered never fires). Destroys itself on exit.
Process {
    id: root

    signal actionTriggered(string key)

    stdout: SplitParser {
        onRead: data => root.actionTriggered(data.trim())
    }

    onExited: root.destroy()

    Component.onCompleted: root.running = true
}
