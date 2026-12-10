pragma Singleton

import QtQuick
import Quickshell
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
    property bool _replaying: false
    property var _batch: null

    readonly property bool presented: active || progress > 0.001 || reveal > 0.001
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

    function openEditMode(screenName) {
        if (root.active)
            return
        root.closeDesktopMenu()
        if (MatusOverlays.activeOverlay)
            MatusOverlays.activeOverlay.close()
        if (MatusOverlays.drawersContent)
            MatusOverlays.drawersContent.closeLauncher()
        const alreadyPresented = root.presented
        root.monitor = screenName !== "" ? screenName : (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "")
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

    function closeEditMode() {
        if (!root.active)
            return
        stageAnimTimer.stop()
        root._stageAnimated = false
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

    // Close anchored widget menu/panel when drawer shifts the card horizontally
    onDrawerOpenChanged: {
        if (root.widgetMenuOpen)
            root.closeWidgetMenu()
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
}
