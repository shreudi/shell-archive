pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property var pinnedApps: MatusConfig.dockPinnedApps
    property list<var> apps: []
    property var _appCache: ({})
    property var _previousKeys: []

    function isPinned(appId) {
        const pinnedList = root.pinnedApps || [];
        return pinnedList.some(id => id.toLowerCase() === appId.toLowerCase());
    }

    function togglePin(appId) {
        let pinnedList = root.pinnedApps || [];
        const normalizedAppId = appId.toLowerCase();
        
        let newPinnedList;
        if (isPinned(appId)) {
            newPinnedList = pinnedList.filter(id => id.toLowerCase() !== normalizedAppId);
        } else {
            newPinnedList = pinnedList.concat([appId]);
        }
        
        MatusConfig.dockPinnedApps = newPinnedList;
    }

    function getDesktopEntry(appId) {
        if (!appId)
            return null;
        return DesktopEntries.heuristicLookup(appId) || null;
    }

    function launchApp(appId) {
        const entry = getDesktopEntry(appId);
        if (entry) {
            entry.execute();
            MatusLogger.log("Taskbar", "Launched app: " + appId);
        } else {
            Quickshell.execDetached([appId]);
            MatusLogger.log("Taskbar", "Executed detached fallback: " + appId);
        }
    }

    function _updateApps() {
        var map = new Map();
        const pinnedList = root.pinnedApps ?? [];

        for (const appId of pinnedList) {
            const key = appId.toLowerCase();
            if (!map.has(key)) {
                map.set(key, {
                    appId: appId,
                    pinned: true,
                    toplevels: []
                });
            }
        }

        var unpinnedRunningApps = [];
        const toplevels = ToplevelManager.toplevels.values;
        for (let i = 0; i < toplevels.length; i++) {
            const toplevel = toplevels[i];
            if (!toplevel || !toplevel.appId)
                continue;
            
            const key = toplevel.appId.toLowerCase();
            
            if (map.has(key)) {
                map.get(key).toplevels.push(toplevel);
            } else {
                const existing = unpinnedRunningApps.find(app => app.key === key);
                if (!existing) {
                    unpinnedRunningApps.push({
                        key: key,
                        appId: toplevel.appId,
                        toplevels: [toplevel]
                    });
                } else {
                    existing.toplevels.push(toplevel);
                }
            }
        }

        if (pinnedList.length > 0 && unpinnedRunningApps.length > 0) {
            map.set("SEPARATOR", { 
                appId: "SEPARATOR", 
                pinned: false, 
                toplevels: [] 
            });
        }

        for (const app of unpinnedRunningApps) {
            map.set(app.key, {
                appId: app.appId,
                pinned: false,
                toplevels: app.toplevels
            });
        }

        var newKeys = Array.from(map.keys());

        for (const oldKey of _previousKeys) {
            if (!map.has(oldKey) && _appCache[oldKey]) {
                _appCache[oldKey].destroy();
                delete _appCache[oldKey];
            }
        }

        var values = [];
        for (const [key, value] of map) {
            if (_appCache[key]) {
                _appCache[key].toplevels = value.toplevels;
                _appCache[key].pinned = value.pinned;
                values.push(_appCache[key]);
            } else {
                const entry = appEntryComp.createObject(root, { 
                    appId: value.appId, 
                    toplevels: value.toplevels, 
                    pinned: value.pinned 
                });
                _appCache[key] = entry;
                values.push(entry);
            }
        }

        _previousKeys = newKeys;
        apps = values;
    }

    Component.onCompleted: {
        _updateApps();
    }

    Timer {
        id: updateTimer

        interval: 100
        repeat: false
        onTriggered: root._updateApps()
    }

    Connections {
        function onObjectInsertedPost(obj) { updateTimer.restart(); }
        function onObjectRemovedPost(obj) { updateTimer.restart(); }

        target: ToplevelManager.toplevels
    }

    // Focus changes don't fire objectInserted/Removed — without this the dock's
    // active indicator stays stale when alt-tabbing between already-open windows.
    Connections {
        function onActiveToplevelChanged() { updateTimer.restart(); }

        target: ToplevelManager
    }

    Connections {
        function onDockPinnedAppsChanged() { updateTimer.restart(); }

        target: MatusConfig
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
