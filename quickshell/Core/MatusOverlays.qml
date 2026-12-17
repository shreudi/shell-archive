pragma Singleton

import QtQuick
import Quickshell
import qs.Services

// Cross-module coordination hub for the unified shell. Three concerns:
//   1. REGISTRY — content modules publish themselves here during construction
//      (Component.onCompleted); parents and siblings read the references back.
//   2. TOGGLE SIGNALS — bar widgets and GlobalShortcuts emit; shell hosts
//      consume. Emitters never hold overlay references.
//   3. LIFECYCLE — overlay registry: warm-panel flush/evict policy (macro
//      transitions, shared idle eviction timer).
Singleton {
    id: root

    // --- Registry (written by content modules, read by shell hosts) ---
    property int activePopups: 0
    property int pendingBarReveals: 0
    property var barContent: null
    property var drawersContent: null
    property var systemTrayPopup: null
    property var taskbarPreviewPopup: null
    property var activeOverlay: null
    property var _prevActiveOverlay: null
    // Overlays currently visible or animating closed (rendered by background feeders).
    property var visibleOverlays: []

    // Composite readiness gate.
    readonly property bool shellReady: MatusConfig.configLoaded === true && barContent !== null && drawersContent !== null

    // --- Overlay Lifecycle Registry ---
    property int evictionInterval: 300000
    property var registry: ({})
    property var lastUsed: ({})
    property int warmCount: 0

    // --- Toggle Signals (emitted by widgets + shortcuts, consumed by hosts) ---
    signal toggleSystemTray(var anchorWidget, var trayItemData)
    signal showTaskbarPreview(var anchorWidget, var appData)
    signal hideTaskbarPreview
    signal confirmUnpinTaskbarApp(string appId)
    signal toggleMediaPlayer(var anchorWidget)
    signal toggleDashboard(var view, var anchorWidget)
    signal toggleActiveWindow(var anchorWidget)
    signal toggleControlCenter
    signal toggleSidebar
    signal togglePowerMenu
    signal toggleNotifPanel
    signal togglePowerProfile(var anchorWidget)
    signal toggleSystemMonitor
    signal toggleLauncher
    signal toggleWallpaperPicker
    signal toggleHub
    signal toggleHubChapter(int chapterIdx, int subPageIdx)
    signal toggleWidgetSettings(int subPageIdx)
    signal pickColor
    signal snipRequested(int mode)
    signal recordRequested(int mode)
    signal recordFullscreenNow
    signal showTextOsd(string icon, string text)
    signal flushOverlays
    signal toggleOverview
    signal openOverview
    signal closeOverview

    // --- Helpers ---
    function registerOverlay(key, loader, warm, interval) {
        const entries = registry
        const wasWarm = entries[key] && entries[key].warm
        if (warm && !wasWarm)
            warmCount++
        else if (!warm && wasWarm)
            warmCount--
        entries[key] = {
            "loader": loader,
            "warm": warm,
            "interval": interval > 0 ? interval : evictionInterval,
            "pendingMethod": "",
            "pendingArgs": null
        }
        registry = entries
        touchOverlay(key)
    }

    function unregisterOverlay(key) {
        const entries = registry
        if (entries[key] && entries[key].warm)
            warmCount--
        delete entries[key]
        registry = entries
    }

    function touchOverlay(key) {
        const stamps = lastUsed
        stamps[key] = Date.now()
        lastUsed = stamps
    }

    function addVisibleOverlay(overlay: var): void {
        if (!overlay)
            return
        if (visibleOverlays.indexOf(overlay) !== -1)
            return
        const next = visibleOverlays.slice()
        next.push(overlay)
        visibleOverlays = next
    }

    function removeVisibleOverlay(overlay: var): void {
        const idx = visibleOverlays.indexOf(overlay)
        if (idx === -1)
            return
        const next = visibleOverlays.slice()
        next.splice(idx, 1)
        visibleOverlays = next
    }

    function visibleOverlaysWhere(predicate: var): var {
        const all = visibleOverlays
        const out = []
        for (let i = 0; i < all.length; i++) {
            const o = all[i]
            if (o && predicate(o))
                out.push(o)
        }
        return out
    }

    function focusOverlay(overlays: var): var {
        if (!overlays || overlays.length === 0)
            return null
        if (activeOverlay && overlays.indexOf(activeOverlay) !== -1)
            return activeOverlay
        return overlays[overlays.length - 1]
    }

    function collectOverlayDents(overlays: var): var {
        if (!overlays || overlays.length === 0)
            return []
        const out = []
        for (let i = 0; i < overlays.length; i++) {
            const d = overlays[i].dent
            if (d)
                out.push(d)
        }
        return out
    }

    function flushOverlay(key) {
        const entry = registry[key]
        if (entry && entry.loader) {
            if (entry.loader.active && (!entry.loader.item || !entry.loader.item.isOpen)) {
                entry.loader.active = false
                // A mid-load flush must drop the queued toggle, or the stale
                // method/args replay on the next activation
                entry.pendingMethod = ""
                entry.pendingArgs = null
            }
        }
    }

    function flushWarmOverlays() {
        for (const key in registry)
            if (registry[key].warm)
                flushOverlay(key)
    }

    function requestOverlay(key, methodName, args) {
        const entry = registry[key]
        if (!entry || !entry.loader)
            return
        touchOverlay(key)
        if (entry.loader.item) {
            const method = methodName || "toggle"
            if (typeof entry.loader.item[method] === "function")
                entry.loader.item[method].apply(entry.loader.item, args || [])
        } else {
            entry.pendingMethod = methodName || "toggle"
            entry.pendingArgs = args || null
            entry.loader.active = true
            notifyLoaded(key)
        }
    }

    function notifyLoaded(key) {
        const entry = registry[key]
        if (!entry || !entry.loader || !entry.loader.item)
            return
        if (entry.pendingMethod !== "") {
            const method = entry.pendingMethod
            const args = entry.pendingArgs
            entry.pendingMethod = ""
            entry.pendingArgs = null
            if (typeof entry.loader.item[method] === "function")
                entry.loader.item[method].apply(entry.loader.item, args || [])
        }
    }

    function requestToolSwitch(tool) {
        toolSwitchTimer.targetTool = tool
        toolSwitchTimer.restart()
    }

    function evictStaleOverlays() {
        const now = Date.now()
        for (const key in registry) {
            const entry = registry[key]
            if (!entry.warm || !entry.loader || !entry.loader.active)
                continue
            const item = entry.loader.item
            if (item && item.isOpen) {
                touchOverlay(key)
                continue
            }
            if (now - (lastUsed[key] || 0) >= entry.interval) {
                MatusLogger.log("Ovl", "Evicting idle warm overlay: " + key)
                flushOverlay(key)
            }
        }
    }

    onActiveOverlayChanged: {
        if (root.activeOverlay !== null && root._prevActiveOverlay !== root.activeOverlay)
            MatusSoundService.playPanel(true)
        root._prevActiveOverlay = root.activeOverlay
    }

    onFlushOverlays: {
        flushWarmOverlays()
        gc()
    }

    Connections {
        function onSleepRequested() {
            root.flushWarmOverlays()
            gc()
        }

        function onLockRequested() {
            root.flushWarmOverlays()
            gc()
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                root.flushWarmOverlays()
                gc()
            }
        }

        target: MatusIdleService
    }

    Connections {
        function onPositionChanged() {
            if (root.activeOverlay)
                root.activeOverlay.close()
            root.flushWarmOverlays()
        }

        target: MatusConfig.bar
    }

    Timer {
        id: evictionTimer

        interval: 60000
        repeat: true
        running: root.warmCount > 0
        onTriggered: root.evictStaleOverlays()
    }

    Timer {
        id: toolSwitchTimer

        property int targetTool: 0

        interval: 50
        onTriggered: {
            if (targetTool === 1)
                root.recordRequested(0)
            else if (targetTool === 2)
                root.pickColor()
            else
                root.snipRequested(0)
        }
    }
}
