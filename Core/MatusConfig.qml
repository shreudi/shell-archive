pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root

    readonly property string configPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/Matushell/settings.json"

    property alias tooltipClickToShow: adapter.tooltipClickToShow
    property alias ccSimultaneousExpand: adapter.ccSimultaneousExpand

    FileView {
        path: root.configPath
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property bool tooltipClickToShow: true
            property bool ccSimultaneousExpand: true
        }
    }
}
