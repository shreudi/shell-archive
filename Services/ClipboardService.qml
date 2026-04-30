pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var history: []
    property int maxItems: 100

    signal historyUpdated()

    Component.onCompleted: refresh()

    Process {
        id: listProc
        command: ["cliphist", "list"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const items = []
                const limit = Math.min(lines.length, root.maxItems)

                for (let i = 0; i < limit; i++) {
                    const line = lines[i]
                    if (!line) continue
                    const tabIdx = line.indexOf("\t")
                    if (tabIdx === -1) continue

                    const id = line.substring(0, tabIdx)
                    const content = line.substring(tabIdx + 1)

                    items.push({
                        "id": id,
                        "content": content,
                        "isImage": content.startsWith("img/") || content.startsWith("image/")
                    })
                }

                root.history = items
                root.historyUpdated()
            }
        }
    }

    function refresh() {
        listProc.running = true
    }

    function copy(entryId) {
        if (!/^\d+$/.test(entryId)) return
        copyProc.command = ["sh", "-c", "cliphist decode " + entryId + " | wl-copy"]
        copyProc.running = true
    }

    Process {
        id: copyProc
        running: false
        onExited: (exitCode) => {
            if (exitCode === 0)
                refresh()
        }
    }

    function deleteEntry(entryId) {
        deleteProc.command = ["cliphist", "delete", entryId]
        deleteProc.running = true
    }

    Process {
        id: deleteProc
        running: false
        onExited: refresh
    }

    function clear() {
        clearProc.running = true
    }

    Process {
        id: clearProc
        command: ["cliphist", "wipe"]
        running: false
        onExited: {
            root.history = []
            root.historyUpdated()
        }
    }

    function search(query) {
        if (!query || query.length === 0) return history
        const lower = query.toLowerCase()
        return history.filter(item =>
            !item.isImage && item.content.toLowerCase().includes(lower)
        )
    }
}
