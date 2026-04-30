pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string _stateUrl: StandardPaths.writableLocation(StandardPaths.GenericStateLocation)
    readonly property string _stateDir: Quickshell.path(_stateUrl)

    property string lastPlayerIdentity: ""
    property var deviceMaxVolumes: ({})
    property var hiddenOutputDeviceNames: []
    property bool suppressOSD: true

    Timer {
        id: osdSuppressTimer
        interval: 2000
        running: true
        onTriggered: root.suppressOSD = false
    }

    function suppressOSDTemporarily() {
        suppressOSD = true
        osdSuppressTimer.restart()
    }

    function set(key, value) {
        if (root.hasOwnProperty(key) && root[key] !== value) {
            root[key] = value
            _save()
        }
    }

    FileView {
        id: fileView
        path: root._stateDir + "/Matushell/session.json"
        watchChanges: true
        onFileChanged: reload()

        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: jsonAdapter
            property string lastPlayerIdentity: ""
            property var deviceMaxVolumes: ({})
            property var hiddenOutputDeviceNames: []

            onLastPlayerIdentityChanged: root.lastPlayerIdentity = lastPlayerIdentity
            onDeviceMaxVolumesChanged: root.deviceMaxVolumes = deviceMaxVolumes
            onHiddenOutputDeviceNamesChanged: root.hiddenOutputDeviceNames = hiddenOutputDeviceNames
        }
    }

    function _save() {
        const adapter = jsonAdapter
        if (!adapter) return
        adapter.lastPlayerIdentity = root.lastPlayerIdentity
        adapter.deviceMaxVolumes = root.deviceMaxVolumes
        adapter.hiddenOutputDeviceNames = root.hiddenOutputDeviceNames
        fileView.writeAdapter()
    }
}
