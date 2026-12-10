pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services

// State owner for the desktop right-click menu and background-widget edit mode.
// The menu uses a two-phase close: closeDesktopMenu() flags desktopMenuClosing,
// the card plays its exit, then finishDesktopMenuClose() clears both flags so
// the window unmaps only after the exit animation lands.
Singleton {
    id: root

    // Desktop menu state
    property bool desktopMenuOpen: false
    property bool desktopMenuClosing: false
    property string desktopMenuScreen: ""
    property real desktopMenuX: 0
    property real desktopMenuY: 0

    // Edit mode state
    property bool active: false
    property string monitor: ""
    property int targetWorkspaceId: 0
    property real progress: _stageAnimated ? 1.0 : 0.0
    property real reveal: _stageAnimated ? 1.0 : 0.0
    property bool drawerOpen: false
    property real drawerProgress: drawerOpen ? 1.0 : 0.0
    property string drawerSection: "widgets"
    property string drawerPage: ""
    property bool widgetMenuOpen: false
    property string widgetMenuTarget: ""
    // Menu and config panel are mutually exclusive; the rect is the target
    // widget's scene-space box both anchor beside
    property bool widgetMenuConfigOpen: false
    property var widgetMenuRect: null
    property string selectedWidget: ""
    property bool confirmOpen: false

    // Drawer rect in screen coords, published by the drawer for drop interception
    property var drawerRect: null

    // Undo/redo (closure stacks, reassigned-only)
    property var undoStack: []
    property var redoStack: []
    property bool _stageAnimated: false
    property bool _openPending: false
    property bool _focusHeld: false
    property bool _closingHold: false
    property bool _postExitTrace: false
    property bool _replaying: false
    property var _batch: null

    readonly property bool _animatingOut: progress > 0.001 || reveal > 0.001
    readonly property bool _settlingClose: !active && !_animatingOut && _closingHold
    readonly property bool presented: active || _animatingOut || _closingHold
    readonly property real cardRadius: Math.round(24 * Theming.radiusMultiplier)
    readonly property bool showBar: active && (drawerSection === "bar" || drawerSection === "style")
    readonly property bool showDock: active && (drawerSection === "dock" || drawerSection === "style")
    readonly property bool canUndo: undoStack.length > 0 && !_replaying
    readonly property bool canRedo: redoStack.length > 0 && !_replaying
    readonly property bool selectionActive: selectedWidget !== ""
    readonly property real currentCardX: viewport ? EditModeLogic.cardX(viewport, drawerProgress) : 0

    // Shrunken-card geometry for the edit screen (primary v1). Real bar and dock
    // shrink inside the card; only the top concaved toolbar and right drawer
    // reserve space outside it.
    readonly property var viewport: {
        var screen = Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        if (!screen)
            return null
        return EditModeLogic.viewportGeometry({
            screenWidth: screen.width,
            screenHeight: screen.height,
            insetTop: 0,
            insetBottom: 0,
            insetLeft: 0,
            insetRight: 0,
            toolbarBand: Math.round(54 * Theming.paddingMultiplier),
            drawerWidth: Math.round(380 * Theming.paddingMultiplier),
            drawerGap: Math.round(16 * Theming.paddingMultiplier),
            margin: Math.round(24 * Theming.paddingMultiplier)
        })
    }

    signal editModeOpening

    // Desktop menu state

    function openDesktopMenu(screenName, x, y) {
        if (root.active)
            return
        root.desktopMenuScreen = screenName
        root.desktopMenuX = x
        root.desktopMenuY = y
        root.desktopMenuOpen = true
        MatusLogger.log("Edit", "Desktop menu opened on " + screenName)
    }

    function closeDesktopMenu() {
        if (!root.desktopMenuOpen || root.desktopMenuClosing)
            return
        root.desktopMenuClosing = true
    }

    function finishDesktopMenuClose() {
        root.desktopMenuClosing = false
        root.desktopMenuOpen = false
    }

    // Edit mode state

    function _liveWsId(monName) {
        var m = Hyprland.monitors.values.find(function (item) {
            return item.name === monName
        })
        return (m && m.activeWorkspace) ? m.activeWorkspace.id : -1
    }

    // Prepare the monitor on an empty workspace before entering edit mode,
    // without restoring back on exit so closing lands seamlessly on empty desktop.
    // Returns true when a workspace switch or special-workspace close was dispatched.
    function _prepareWorkspace(monName) {
        if (!monName) {
            root.targetWorkspaceId = 0
            MatusLogger.log("Edit", "prepareWorkspace: empty monName")
            return false
        }
        var mData = Hyprland.monitors.values.find(function (m) {
            return m.name === monName
        })
        if (!mData || !mData.activeWorkspace) {
            root.targetWorkspaceId = 0
            MatusLogger.log("Edit", "prepareWorkspace: missing monitor/activeWorkspace for " + monName)
            return false
        }
        var switched = false
        var ipcSpecial = mData.lastIpcObject ? mData.lastIpcObject.specialWorkspace : null
        var specialWs = (ipcSpecial && ipcSpecial.name) ? ipcSpecial : mData.specialWorkspace
        MatusLogger.log("Edit", "prepareWorkspace mon=" + monName + " curWs=" + mData.activeWorkspace.id + " (" + mData.activeWorkspace.name + ") ipcSpecial=" + JSON.stringify(ipcSpecial) + " activeWsToplevels=" + ((mData.activeWorkspace.toplevels && mData.activeWorkspace.toplevels.values) ? mData.activeWorkspace.toplevels.values.length : -1))
        if (specialWs && specialWs.name !== "" && specialWs.id !== 0) {
            var specName = specialWs.name || ""
            var cleanSpec = specName.startsWith("special:") ? specName.substring(8) : specName
            if (!cleanSpec)
                cleanSpec = "special"
            MatusLogger.log("Edit", "prepareWorkspace closing specialWs=" + cleanSpec)
            Hyprland.dispatch("hl.dsp.focus({ monitor = \"" + monName + "\" })")
            Hyprland.dispatch("hl.dsp.workspace.toggle_special(\"" + cleanSpec + "\")")
            switched = true
        }
        var curWs = mData.activeWorkspace.id > 0 ? mData.activeWorkspace.id : 1
        var hasWindows = (mData.activeWorkspace.toplevels && mData.activeWorkspace.toplevels.values) ? mData.activeWorkspace.toplevels.values.length > 0 : false
        var toplevels = Hyprland.toplevels.values
        if (!hasWindows) {
            for (var i = 0; i < toplevels.length; i++) {
                var win = toplevels[i]
                if (win && win.workspace && win.workspace.id === curWs) {
                    hasWindows = true
                    break
                }
            }
        }
        MatusLogger.log("Edit", "prepareWorkspace hasWindows=" + hasWindows + " curWs=" + curWs + " totalToplevels=" + toplevels.length)
        if (!hasWindows && curWs < MatusLockService.workspaceIdSentinel) {
            root.targetWorkspaceId = curWs
            MatusLogger.log("Edit", "prepareWorkspace already empty -> stay on ws=" + curWs + " switched=" + switched)
            return switched
        }
        var emptyMap = MatusLockService.allocateEmptyWorkspaces({
            "monitors": [
                {
                    "name": monName,
                    "activeWorkspaceId": curWs,
                    "index": 0
                }
            ],
            "windowList": toplevels,
            "allMonitors": Hyprland.monitors.values
        })
        var emptyWs = emptyMap[monName] || (curWs + 1)
        root.targetWorkspaceId = emptyWs
        MatusLogger.log("Edit", "prepareWorkspace dispatching switch curWs=" + curWs + " -> emptyWs=" + emptyWs)
        Hyprland.dispatch("hl.dsp.focus({ monitor = \"" + monName + "\" })")
        Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + emptyWs + "\" })")
        return true
    }

    function _activateEditMode(alreadyPresented) {
        root._openPending = false
        MatusLogger.log("Edit", "activateEditMode alreadyPresented=" + alreadyPresented + " targetWs=" + root.targetWorkspaceId + " liveWs=" + root._liveWsId(root.monitor))
        root.drawerSection = "widgets"
        root.drawerPage = ""
        root.drawerOpen = true
        root.editModeOpening()
        root.active = true
        if (alreadyPresented)
            root._stageAnimated = true
        else
            stageAnimTimer.restart()
        MatusLogger.log("Edit", "Edit mode entered on " + root.monitor)
    }

    function _anchorWorkspace() {
        var ws = null
        if (root.targetWorkspaceId > 0) {
            ws = Hyprland.workspaces.values.find(function (w) {
                return w.id === root.targetWorkspaceId
            })
        }
        if (!ws || ws.name.startsWith("special:")) {
            var cur = Hyprland.focusedWorkspace
            if (cur && cur.id > 0 && !cur.name.startsWith("special:"))
                ws = cur
        }
        if (ws && ws.id > 0 && !ws.name.startsWith("special:")) {
            MatusLogger.log("Edit", "anchorWorkspace activate ws=" + ws.id + " (" + ws.name + ")")
            ws.activate()
        }
    }

    function openEditMode(screenName) {
        MatusLogger.log("Edit", "openEditMode screenName=" + JSON.stringify(screenName) + " active=" + root.active + " pending=" + root._openPending + " presented=" + root.presented)
        if (root.active || root._openPending)
            return
        postExitTraceTimer.stop()
        focusReleaseTimer.stop()
        unmapHoldTimer.stop()
        root._focusHeld = false
        root._closingHold = false
        root._postExitTrace = false
        root.closeDesktopMenu()
        if (MatusOverlays.activeOverlay)
            MatusOverlays.activeOverlay.close()
        if (MatusOverlays.drawersContent)
            MatusOverlays.drawersContent.closeLauncher()
        const alreadyPresented = root.presented
        root.monitor = screenName !== "" ? screenName : (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "")
        if (!alreadyPresented && root._prepareWorkspace(root.monitor)) {
            root._openPending = true
            entryDelayTimer.restart()
            return
        }
        root._activateEditMode(alreadyPresented)
    }

    function closeEditMode() {
        MatusLogger.log("Edit", "closeEditMode active=" + root.active + " pending=" + root._openPending + " targetWs=" + root.targetWorkspaceId + " liveWs=" + root._liveWsId(root.monitor))
        if (root._openPending) {
            entryDelayTimer.stop()
            root._openPending = false
        }
        if (!root.active)
            return
        // Anchor the empty workspace 50ms before dropping OnDemand focus and before unmap (gotchas §12).
        root._anchorWorkspace()
        root._focusHeld = true
        root._closingHold = true
        focusReleaseTimer.restart()
        stageAnimTimer.stop()
        root._stageAnimated = false
        root._postExitTrace = true
        postExitTraceTimer.restart()
        root.active = false
    }

    function revealAt(centreX, spanW) {
        return EditModeLogic.revealAt(root.reveal, centreX, spanW, MatusMotion.editRevealBand)
    }

    function openCatalogue(section) {
        if (!root.active)
            return
        root.drawerSection = section !== "" ? section : "widgets"
        root.drawerPage = ""
        root.drawerOpen = true
    }

    function pointInDrawer(screenX, screenY) {
        var r = root.drawerRect
        if (!r || !root.drawerOpen)
            return false
        return screenX >= r.x && screenX <= r.x + r.width && screenY >= r.y && screenY <= r.y + r.height
    }

    // Enable a widget type, optionally at a dropped canvas position.
    function addWidget(registryId, canvasX, canvasY) {
        var node = MatusWidgetRegistry.configNode(registryId)
        if (!node)
            return
        var prevEnabled = node.enabled === true
        var hasPos = node.x !== undefined
        var prevX = node.x
        var prevY = node.y
        root.historyPush({
            undo: () => {
                node.enabled = prevEnabled
                if (hasPos) {
                    node.x = prevX
                    node.y = prevY
                }
            },
            redo: () => {
                node.enabled = true
                if (hasPos && canvasX !== undefined) {
                    node.x = canvasX
                    node.y = canvasY
                }
            }
        })
        node.enabled = true
        if (hasPos && canvasX !== undefined) {
            node.x = canvasX
            node.y = canvasY
        }
        MatusLogger.log("Edit", "Added widget " + registryId)
    }

    // Disable a widget type (per-type model: removal = disable).
    function removeWidget(registryId) {
        var node = MatusWidgetRegistry.configNode(registryId)
        if (!node || node.enabled === undefined)
            return
        var prevEnabled = node.enabled === true
        var hasPos = node.x !== undefined
        var prevX = node.x
        var prevY = node.y
        root.historyPush({
            undo: () => {
                node.enabled = prevEnabled
                if (hasPos) {
                    node.x = prevX
                    node.y = prevY
                }
            },
            redo: () => {
                node.enabled = false
            }
        })
        node.enabled = false
        if (root.selectedWidget === registryId)
            root.clearSelection()
        MatusLogger.log("Edit", "Removed widget " + registryId)
    }

    // Undoable raw config mutation helper used by menu actions: applies a patch
    // to a widget node and records the reverse.
    function patchWidget(registryId, patch, undoPatch) {
        var node = MatusWidgetRegistry.configNode(registryId)
        if (!node)
            return
        root.historyPush({
            undo: () => {
                for (var k in undoPatch)
                    node[k] = undoPatch[k]
            },
            redo: () => {
                for (var k2 in patch)
                    node[k2] = patch[k2]
            }
        })
        for (var key in patch)
            node[key] = patch[key]
    }

    function openWidgetMenu(targetId, rect) {
        root.widgetMenuTarget = targetId
        root.widgetMenuRect = rect
        root.widgetMenuConfigOpen = false
        root.widgetMenuOpen = true
        root.selectedWidget = targetId
    }

    function openWidgetSettings(targetId, rect) {
        root.widgetMenuTarget = targetId
        root.widgetMenuRect = rect
        root.widgetMenuOpen = true
        root.widgetMenuConfigOpen = true
        root.selectedWidget = MatusWidgetRegistry.isEnabled(targetId) ? targetId : ""
    }

    function toggleWidget(registryId) {
        if (MatusWidgetRegistry.isEnabled(registryId))
            root.removeWidget(registryId)
        else
            root.addWidget(registryId)
    }

    function removeAllWidgets() {
        var entries = MatusWidgetRegistry.entries
        root.historyBeginBatch()
        for (var i = 0; i < entries.length; i++) {
            var id = entries[i].id
            if (MatusWidgetRegistry.isEnabled(id))
                root.removeWidget(id)
        }
        root.historyEndBatch()
        MatusLogger.log("Edit", "Removed all background widgets")
    }

    function closeWidgetMenu() {
        root.widgetMenuOpen = false
        root.widgetMenuTarget = ""
        root.widgetMenuConfigOpen = false
    }

    function selectWidget(targetId) {
        root.selectedWidget = targetId
    }

    function clearSelection() {
        root.selectedWidget = ""
    }

    // Escape ladder shared by the chrome window.
    function escapePressed() {
        if (!root.active)
            return false
        var action = EditModeLogic.resolveEscape({
            widgetMenuOpen: root.widgetMenuOpen,
            drawerOpen: root.drawerOpen,
            selectionActive: root.selectionActive
        })
        if (action === "closeWidgetMenu")
            root.closeWidgetMenu()
        else if (action === "closeDrawer")
            root.drawerOpen = false
        else if (action === "clearSelection")
            root.clearSelection()
        else
            root.closeEditMode()
        return true
    }

    function historyPush(entry) {
        if (!root.active || root._replaying)
            return
        if (root._batch) {
            root._batch.entries.push(entry)
            return
        }
        root._commit(entry)
    }

    function historyBeginBatch() {
        if (!root._batch)
            root._batch = {
                entries: []
            }
    }

    function historyEndBatch() {
        if (!root._batch)
            return
        var batch = root._batch
        root._batch = null
        if (batch.entries.length === 0)
            return
        if (batch.entries.length === 1) {
            root._commit(batch.entries[0])
            return
        }
        root._commit({
            undo: () => {
                for (var i = batch.entries.length - 1; i >= 0; i--)
                    batch.entries[i].undo()
            },
            redo: () => {
                for (var i = 0; i < batch.entries.length; i++)
                    batch.entries[i].redo()
            }
        })
    }

    function undo() {
        if (!root.canUndo)
            return
        root._replaying = true
        var popped = EditModeLogic.undoPop(root.undoStack)
        root.undoStack = popped.stack
        popped.entry.undo()
        root.redoStack = EditModeLogic.undoPush(root.redoStack, popped.entry)
        root._replaying = false
    }

    function redo() {
        if (!root.canRedo)
            return
        root._replaying = true
        var popped = EditModeLogic.undoPop(root.redoStack)
        root.redoStack = popped.stack
        popped.entry.redo()
        root.undoStack = EditModeLogic.undoPush(root.undoStack, popped.entry)
        root._replaying = false
    }

    function historyClear() {
        root.undoStack = []
        root.redoStack = []
        root._batch = null
    }

    function _commit(entry) {
        root.undoStack = EditModeLogic.undoPush(root.undoStack, entry)
        root.redoStack = []
    }

    // Teardown on exit; auto-exit on session lock.
    onActiveChanged: {
        if (root.active)
            return
        stageAnimTimer.stop()
        root._stageAnimated = false
        root.closeWidgetMenu()
        root.clearSelection()
        root.drawerOpen = false
        root.drawerSection = "widgets"
        root.drawerPage = ""
        root.confirmOpen = false
        root.historyClear()
        MatusLogger.log("Edit", "Edit mode exited")
    }

    onPresentedChanged: {
        MatusLogger.log("Edit", "onPresentedChanged presented=" + root.presented + " targetWs=" + root.targetWorkspaceId + " liveWs=" + root._liveWsId(root.monitor))
        if (!root.presented)
            root.targetWorkspaceId = 0
    }

    on_SettlingCloseChanged: {
        if (root._settlingClose && !unmapHoldTimer.running) {
            root._anchorWorkspace()
            unmapHoldTimer.restart()
        }
    }

    // Close anchored widget menu/panel when drawer shifts the card horizontally
    onDrawerOpenChanged: {
        if (root.widgetMenuOpen)
            root.closeWidgetMenu()
    }

    // 50ms IPC head start before dropping EditModeChromeWindow keyboardFocus (gotchas §12)
    Timer {
        id: focusReleaseTimer

        interval: 50
        repeat: false
        onTriggered: {
            root._focusHeld = false
        }
    }

    // 50ms IPC head start after ws.activate() before unmapping overlay surfaces (gotchas §12)
    Timer {
        id: unmapHoldTimer

        interval: 50
        repeat: false
        onTriggered: {
            root._closingHold = false
        }
    }

    // Wait for Hyprland's workspace switch transition (matches MatusLockService.lockDelayTimer)
    Timer {
        id: entryDelayTimer

        interval: 260
        repeat: false
        onTriggered: {
            MatusLogger.log("Edit", "entryDelayTimer triggered pending=" + root._openPending + " targetWs=" + root.targetWorkspaceId + " liveWs=" + root._liveWsId(root.monitor))
            if (root._openPending)
                root._activateEditMode(false)
        }
    }

    // Keep Hyprland workspace/focus event tracing active shortly after exit
    Timer {
        id: postExitTraceTimer

        interval: 1200
        repeat: false
        onTriggered: {
            MatusLogger.log("Edit", "postExitTrace end liveWs=" + root._liveWsId(root.monitor))
            root._postExitTrace = false
        }
    }

    // Let the lifted Top layer and overlay chrome map before shrinking the card
    Timer {
        id: stageAnimTimer

        interval: 16
        repeat: false
        onTriggered: {
            if (root.active)
                root._stageAnimated = true
        }
    }

    Behavior on progress {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Behavior on reveal {
        NumberAnimation {
            duration: root._stageAnimated ? MatusMotion.durationEditRevealIn : MatusMotion.durationEditRevealOut
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandard
        }
    }

    Behavior on drawerProgress {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Connections {
        function onLockedChanged() {
            if (MatusLockService.locked)
                root.closeEditMode()
        }

        target: MatusLockService
    }

    Connections {
        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff)
                root.closeEditMode()
        }

        target: MatusIdleService
    }

    Connections {
        function onRawEvent(event) {
            if (!root._openPending && !root.presented && !root._postExitTrace)
                return
            if (event.name === "workspace" || event.name === "workspacev2" || event.name === "focusedmon" || event.name === "focusedmonv2" || event.name === "activespecial" || event.name === "activewindow")
                MatusLogger.log("Edit", "hypr event=" + event.name + " data=" + event.data)
        }

        target: Hyprland
    }
}
