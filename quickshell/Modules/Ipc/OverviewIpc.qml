pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

IpcHandler {
    id: root

    function toggle() {
        MatusOverlays.toggleOverview()
    }

    function open() {
        MatusOverlays.openOverview()
    }

    function close() {
        MatusOverlays.closeOverview()
    }

    target: "overview"
}
