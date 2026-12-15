pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Control Center view in the sidebar: header, scrolling single-panel quick toggle grid,
// bottom tray for editing toggles, edit mode control hint pill, and encapsulated detail sheets.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property bool settingsOpen: false
    property var bar: null
    property alias editMode: body.editMode

    // --- Signals ---
    signal openDialogRequested(string dialogId)
    signal dispatchAfterCloseRequested(var actionFn)
    signal closeRequested

    ControlCenterBody {
        id: body

        anchors.fill: parent
        isOpen: root.isOpen
        settingsOpen: root.settingsOpen
        bar: root.bar
        headerStyle: MatusConfig.sidebar.headerStyle
        fillGridHeight: true
        fadeOnOverflow: true
        scrollableTray: false
        onHeaderStyleSelected: style => MatusConfig.sidebar.headerStyle = style
        onOpenDialogRequested: dialogId => root.openDialogRequested(dialogId)
        onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
        onCloseRequested: root.closeRequested()
    }
}
