pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root

    // --- State Storage Path ---

    readonly property string statePath: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matushell/state.json"

    // --- Public API ---

    property alias idleInhibited: adapter.idleInhibited
    property alias lastPlayerIdentity: adapter.lastPlayerIdentity
    property alias disableShellOnFullscreen: adapter.disableShellOnFullscreen
    property bool desktopWidgetEditing: false
    readonly property bool stateLoaded: stateFile._fileLoaded

    property alias gamemodeActive: adapter.gamemodeActive
    property alias gamemodePrevDnd: adapter.gamemodePrevDnd
    property alias gamemodePrevKeepAwake: adapter.gamemodePrevKeepAwake
    property alias gamemodePrevCava: adapter.gamemodePrevCava
    property alias gamemodePrevWallpaper: adapter.gamemodePrevWallpaper

    property alias pomodoroFocusTime: adapter.pomodoroFocusTime
    property alias pomodoroBreakTime: adapter.pomodoroBreakTime
    property alias pomodoroAutoContinue: adapter.pomodoroAutoContinue
    property alias pomodoroMode: adapter.pomodoroMode
    property alias pomodoroRotations: adapter.pomodoroRotations
    property alias pomodoroRemainingTime: adapter.pomodoroRemainingTime
    property alias pomodoroActive: adapter.pomodoroActive
    property alias pomodoroTargetTimestamp: adapter.pomodoroTargetTimestamp
    property alias pomodoroFinished: adapter.pomodoroFinished

    // --- Local State & Synchronization ---

    Timer {
        id: blockReloadTimer

        interval: 500
        repeat: false
    }

    Timer {
        id: manualReloadTimer

        interval: 100
        repeat: false
        onTriggered: stateFile.reload()
    }

    // Coalesce burst property writes from saveState
    Timer {
        id: writeDebounceTimer

        interval: 100
        repeat: false
        onTriggered: stateFile.writeAdapter()
    }

    FileView {
        id: stateFile

        property bool _fileLoaded: false

        path: root.statePath
        watchChanges: true
        blockLoading: true

        Component.onDestruction: {
            if (writeDebounceTimer.running)
                stateFile.writeAdapter()
        }

        onFileChanged: {
            if (!blockReloadTimer.running)
                manualReloadTimer.restart()
        }
        onLoaded: {
            _fileLoaded = true
        }
        onAdapterUpdated: {
            if (_fileLoaded) {
                blockReloadTimer.restart()
                writeDebounceTimer.restart()
            }
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                if (!_fileLoaded) {
                    _fileLoaded = true
                    writeAdapter()
                }
            }
        }

        JsonAdapter {
            id: adapter

            property bool idleInhibited: false
            property string lastPlayerIdentity: ""
            property bool disableShellOnFullscreen: false
            property bool gamemodeActive: false
            property bool gamemodePrevDnd: false
            property bool gamemodePrevKeepAwake: false
            property bool gamemodePrevCava: true
            property bool gamemodePrevWallpaper: true
            property int pomodoroFocusTime: 1500
            property int pomodoroBreakTime: 300
            property bool pomodoroAutoContinue: false
            property int pomodoroMode: 0
            property int pomodoroRotations: 0
            property int pomodoroRemainingTime: 1500
            property bool pomodoroActive: false
            property double pomodoroTargetTimestamp: 0
            property bool pomodoroFinished: false
        }
    }
}
