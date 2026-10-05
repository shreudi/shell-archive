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
    // Transient: a desktop widget is capturing keyboard input (todo/notes
    // edit mode). Never persisted — gates the bgwidgets layer focus only.
    property bool desktopWidgetEditing: false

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

    FileView {
        id: stateFile

        property bool _fileLoaded: false

        path: root.statePath
        watchChanges: true
        blockLoading: true
        onFileChanged: {
            if (!blockReloadTimer.running)
                manualReloadTimer.restart();
        }
        onLoaded: {
            _fileLoaded = true;
        }
        onAdapterUpdated: {
            if (_fileLoaded) {
                blockReloadTimer.restart();
                writeAdapter();
            }
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                if (!_fileLoaded) {
                    _fileLoaded = true;
                    writeAdapter();
                }
            }
        }

        JsonAdapter {
            id: adapter

            property bool idleInhibited: false
            property string lastPlayerIdentity: ""
            property bool disableShellOnFullscreen: false
        }
    }
}
