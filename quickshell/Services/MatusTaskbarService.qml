pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property var pinnedApps: MatusConfig.dock.pinnedApps
    property var apps: []
    property int entriesRevision: 0
    // Launch feedback: lowercased appIds launched but not showing a window yet
    // (appId -> wall-clock start). isLaunching() reads this, so bindings calling
    // it re-evaluate on every reassignment.
    property var _launching: ({})
    // Cache of TaskbarAppEntry QtObjects keyed by appId. Preserves object identity
    // across updates so delegate bindings track property changes without rebuilds.
    property var _appCache: ({})
    property var _previousKeys: []

    function isPinned(appId) {
        const pinnedList = root.pinnedApps || []
        return pinnedList.some(id => id.toLowerCase() === appId.toLowerCase())
    }

    function togglePin(appId) {
        let pinnedList = root.pinnedApps || []
        const normalizedAppId = appId.toLowerCase()

        let newPinnedList
        if (isPinned(appId)) {
            newPinnedList = pinnedList.filter(id => id.toLowerCase() !== normalizedAppId)
        } else {
            newPinnedList = pinnedList.concat([appId])
        }

        MatusConfig.dock.pinnedApps = newPinnedList
    }

    function getDesktopEntry(appId) {
        if (!appId)
            return null
        return DesktopEntries.heuristicLookup(appId) || null
    }

    function isLaunching(appId) {
        if (!appId)
            return false
        return root._launching[appId.toLowerCase()] !== undefined
    }

    function launchApp(appId) {
        const entry = getDesktopEntry(appId)
        if (entry) {
            // DesktopEntry.execute() inherits quickshell's CWD when the entry
            // has no Path= key — pass $HOME explicitly so apps (thunar, terminals)
            // don't open inside ~/.config/quickshell/matushell.
            Quickshell.execDetached({
                command: entry.command,
                workingDirectory: entry.workingDirectory || Quickshell.env("HOME")
            })
            MatusLogger.log("Taskbar", "Launched app: " + appId)
        } else {
            Quickshell.execDetached({
                command: [appId],
                workingDirectory: Quickshell.env("HOME")
            })
            MatusLogger.log("Taskbar", "Executed detached fallback: " + appId)
        }

        // Dock icons bounce until the window appears (or the sweep drops it).
        const key = appId.toLowerCase()
        const next = Object.assign({}, root._launching)
        next[key] = Date.now()
        root._launching = next
    }

    function _updateApps() {
        var map = new Map()
        const pinnedList = root.pinnedApps ?? []

        for (const appId of pinnedList) {
            const key = appId.toLowerCase()
            if (!map.has(key)) {
                map.set(key, {
                    appId: appId,
                    pinned: true,
                    toplevels: []
                })
            }
        }

        var unpinnedRunningApps = []
        const toplevels = ToplevelManager.toplevels.values
        for (let i = 0; i < toplevels.length; i++) {
            const toplevel = toplevels[i]
            if (!toplevel || !toplevel.appId)
                continue
            const key = toplevel.appId.toLowerCase()

            if (map.has(key)) {
                map.get(key).toplevels.push(toplevel)
            } else {
                const existing = unpinnedRunningApps.find(app => app.key === key)
                if (!existing) {
                    unpinnedRunningApps.push({
                        key: key,
                        appId: toplevel.appId,
                        toplevels: [toplevel]
                    })
                } else {
                    existing.toplevels.push(toplevel)
                }
            }
        }

        if (pinnedList.length > 0 && unpinnedRunningApps.length > 0) {
            map.set("SEPARATOR", {
                appId: "SEPARATOR",
                pinned: false,
                toplevels: []
            })
        }

        for (const app of unpinnedRunningApps) {
            map.set(app.key, {
                appId: app.appId,
                pinned: false,
                toplevels: app.toplevels
            })
        }

        var newKeys = Array.from(map.keys())
        var keysChanged = newKeys.length !== _previousKeys.length || newKeys.some((k, i) => k !== _previousKeys[i])

        for (const oldKey of _previousKeys) {
            if (!map.has(oldKey) && _appCache[oldKey]) {
                _appCache[oldKey].destroy()
                delete _appCache[oldKey]
            }
        }

        for (const [key, value] of map) {
            if (_appCache[key]) {
                // In-place property update — reactive delegate bindings pick this
                // up without needing a model reassignment.
                _appCache[key].toplevels = value.toplevels
                _appCache[key].pinned = value.pinned
            } else {
                const entry = appEntryComp.createObject(root, {
                    appId: value.appId,
                    toplevels: value.toplevels,
                    pinned: value.pinned
                })
                _appCache[key] = entry
            }
        }

        // Only rebuild the model array when the app set/order changed. Focus shifts
        // and toplevel churn update cached entries in-place, avoiding delegate
        // destruction/recreation (see .agents/docs/constraints/performance.md section 7).
        if (keysChanged) {
            var values = []
            for (const key of newKeys) {
                values.push(_appCache[key])
            }
            apps = values
        }

        _previousKeys = newKeys

        // Clear launch feedback for apps whose window has appeared.
        if (Object.keys(root._launching).length > 0) {
            let settled = null
            for (const key in root._launching) {
                const entry = map.get(key)
                if (entry && entry.toplevels.length > 0) {
                    if (!settled)
                        settled = Object.assign({}, root._launching)
                    delete settled[key]
                }
            }
            if (settled)
                root._launching = settled
        }
    }

    Component.onCompleted: {
        _updateApps()
    }

    Timer {
        id: updateTimer

        interval: 100
        repeat: false
        onTriggered: root._updateApps()
    }

    // Backstop: drop launch markers that never produced a window (failed or
    // single-instance launch) so the dock doesn't bounce forever.
    Timer {
        interval: 2000
        running: Object.keys(root._launching).length > 0
        onTriggered: {
            const now = Date.now()
            let stale = null
            for (const key in root._launching) {
                if (now - root._launching[key] > 10000) {
                    if (!stale)
                        stale = Object.assign({}, root._launching)
                    delete stale[key]
                }
            }
            if (stale)
                root._launching = stale
        }
    }

    Connections {
        function onObjectInsertedPost(obj) {
            updateTimer.restart()
        }
        function onObjectRemovedPost(obj) {
            updateTimer.restart()
        }

        target: ToplevelManager.toplevels
    }

    // Focus changes don't fire objectInserted/Removed — without this the dock's
    // active indicator stays stale when alt-tabbing between already-open windows.
    Connections {
        function onActiveToplevelChanged() {
            updateTimer.restart()
        }

        target: ToplevelManager
    }

    Connections {
        function onPinnedAppsChanged() {
            updateTimer.restart()
        }

        target: MatusConfig.dock
    }

    // Re-evaluate app entries and notify delegates when Quickshell finishes scanning
    // or rescanning desktop entries in the background.
    Connections {
        function onApplicationsChanged() {
            root.entriesRevision++
            updateTimer.restart()
        }

        target: DesktopEntries
    }

    Component {
        id: appEntryComp

        TaskbarAppEntry {}
    }

    component TaskbarAppEntry: QtObject {
        required property string appId
        property var toplevels: []
        property int toplevelCount: toplevels.length
        property bool pinned
    }
}
