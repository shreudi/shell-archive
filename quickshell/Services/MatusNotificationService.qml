pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.Core

Item {
    id: root

    // --- Public API ---
    property var notifications: []
    property var popups: []
    property bool popupsPaused: false
    // Deck cap shared with the popup UI: popups beyond this index have no
    // card, so their expiry must be handled here instead of by the card
    readonly property int maxPopupCount: 3
    // Live (undismissed) cap, deliberately independent of historyMaxEntries: history
    // depth is a persistence concern, not a reason to hold thousands of live fdo handles
    readonly property int maxActiveCount: 50
    // Closed notifications are always spliced out of the list, so the active count is the list length
    readonly property int notificationCount: notifications.length
    readonly property int unreadCount: notificationCount
    readonly property alias dndEnabled: _internal.dndEnabled
    readonly property bool fullscreenActive: MatusHyprlandState.isMonitorFullscreen(Hyprland.focusedMonitor)

    // --- Local State ---
    property bool _addGateBusy: false
    property var _pendingQueue: []
    property real lastPopupTick: 0
    property int actionProcessCount: 0

    // --- History State ---
    // Persisted mirror of received notifications (plain JSON snapshots, newest first).
    // Live list and history are independent stores: dismissal/clear never touches history.
    property var historyList: []
    readonly property int historyCount: historyList.length
    // Grouped UI collapses per-app so a deep history stays browsable; images are
    // disk-cached per entry and swept only when their history entry is removed
    readonly property int historyMaxEntries: 3000
    readonly property string imageCacheDir: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "") + "/matushell/notif-images"
    property bool historyLoaded: false
    property var _pendingHistory: []
    property int _historySeq: 0

    // --- Image Cache State ---
    // Serialized jobs rendering image://qsimage URLs to PNG (see cacheProviderImage)
    property var imageCacheQueue: []
    property bool imageCacheBusy: false
    property string grabTargetPath: ""
    property var grabSavedCallback: null
    property int imageCacheJobId: 0

    signal notificationAdded(var notifData)
    signal notificationRemoved(var notifData)
    signal popupAdded(var notifData)
    signal popupRemoved(var notifData)
    signal closeListRequested

    function sendNotification(icon, title, body, critical, appName, timeout) {
        const args = ["notify-send", "-a", appName || "Matushell"]
        if (critical)
            args.push("-u", "critical")
        if (timeout && timeout > 0)
            args.push("-t", timeout.toString())
        if (icon)
            args.push("-i", icon)
        args.push(title || "", body || "")
        Quickshell.execDetached(args)
    }

    // Interactive notification: actions are [key, label] pairs rendered as
    // clickable chips (both in the fdo client and our own popup cards). The
    // persistent notify-send client reports the invoked key through onAction;
    // "view" handlers typically open the matching dashboard view.
    function sendNotificationActions(icon, title, body, critical, appName, actions, onAction) {
        // Cap concurrent -A clients: each pins a notify-send process for up to
        // the 1h watchdog window, so un-actioned interactive notifications
        // would otherwise pile up processes indefinitely
        if (actionProcessCount >= 3) {
            MatusLogger.warn("Notif", "Interactive notification cap hit, sending without actions")
            sendNotification(icon, title, body, critical, appName, 10000)
            return
        }
        const args = ["notify-send", "-a", appName || "Matushell"]
        if (critical)
            args.push("-u", "critical")
        if (icon)
            args.push("-i", icon)
        for (let i = 0; i < actions.length; i++)
            args.push("-A", actions[i][0] + "=" + actions[i][1])
        args.push(title || "", body || "")

        const proc = actionProcessComp.createObject(root, {
            "command": args
        })
        if (!proc) {
            MatusLogger.warn("Notif", "Failed to create action process, sending without actions")
            sendNotification(icon, title, body, critical, appName, 10000)
            return
        }
        actionProcessCount++
        proc.finished.connect(function () {
            root.actionProcessCount--
        })
        proc.actionTriggered.connect(onAction)
    }

    function shouldShowPopup(urgency) {
        if (urgency === NotificationUrgency.Critical && MatusConfig.appearance.showCriticalAlways)
            return true
        if (_internal.dndEnabled)
            return false
        if (!MatusConfig.appearance.notifFullscreenPopups && fullscreenActive)
            return false
        return true
    }

    function toggleDnd() {
        _internal.dndEnabled = !_internal.dndEnabled
    }

    function setDnd(enabled) {
        _internal.dndEnabled = enabled
    }

    function dismissNotification(notifData) {
        if (notifData)
            notifData.dismiss()
        _removeFromList(notifData)
    }

    function clearAll() {
        MatusLogger.log("Notif", "Clearing all notifications")
        var toRemove = notifications.slice()
        for (var i = 0; i < toRemove.length; i++) {
            if (toRemove[i] && !toRemove[i].closed)
                toRemove[i].dismiss()
        }
        notifications = []
        _dismissAllPopups()
    }

    // "now" / "5m ago" / "3h ago" / "2d ago" for a creation timestamp.
    // Not reactive on its own: cards pair it with a 30s tick to re-render.
    function relativeTime(ts) {
        if (!ts)
            return "now"
        const diff = Date.now() - ts
        const mins = Math.floor(diff / 60000)
        if (mins < 1)
            return "now"
        if (mins < 60)
            return mins + "m ago"
        const hrs = Math.floor(mins / 60)
        if (hrs < 24)
            return hrs + "h ago"
        return Math.floor(hrs / 24) + "d ago"
    }

    function removeFromHistory(notifId) {
        var idx = -1
        for (var i = 0; i < historyList.length; i++) {
            if (historyList[i].notifId === notifId) {
                idx = i
                break
            }
        }
        if (idx === -1)
            return
        var newList = historyList.slice()
        newList.splice(idx, 1)
        historyList = newList
        MatusLogger.log("Notif", "History entry removed: " + notifId)
        _saveHistory()
        cleanupOrphanImages()
    }

    function removeFromHistoryBatch(notifIds) {
        if (!notifIds || notifIds.length === 0)
            return
        var idMap = {}
        for (var i = 0; i < notifIds.length; i++)
            idMap[notifIds[i]] = true
        var newList = []
        for (var j = 0; j < historyList.length; j++) {
            if (!idMap[historyList[j].notifId])
                newList.push(historyList[j])
        }
        if (newList.length === historyList.length)
            return
        historyList = newList
        MatusLogger.log("Notif", "History entries removed in batch: " + notifIds.length)
        _saveHistory()
        cleanupOrphanImages()
    }

    function clearHistory() {
        MatusLogger.log("Notif", "Clearing notification history")
        historyList = []
        _saveHistory()
        cleanupOrphanImages()
    }

    function dismissPopup(notifData) {
        if (!notifData)
            return
        notifData.popup = false
        _removeFromPopups(notifData)
        popupRemoved(notifData)
    }

    function setPopupsPaused(paused) {
        popupsPaused = paused
        lastPopupTick = 0
        _updatePopupTimers()
    }

    function _updatePopupTimers() {
        for (var i = 0; i < popups.length; i++) {
            if (!popups[i])
                continue
            if (i < maxPopupCount) {
                if (!popupsPaused)
                    popups[i].resumeTimer()
                else
                    popups[i].pauseTimer()
            } else {
                popups[i].pauseTimer()
            }
        }
    }

    function _notifDedupKey(nd) {
        if (!nd)
            return ""

        var app = (nd.appName || "").toString()
        var summary = (nd.summary || "").toString()
        var body = (nd.body || "").toString()
        var urgency = nd.urgency
        var icon = (nd.appIcon || "").toString()
        if (!app && !summary && !body)
            return ""

        return app + "\x00" + summary + "\x00" + body + "\x00" + urgency + "\x00" + icon
    }

    function _findDuplicatePopup(notifData) {
        var key = _notifDedupKey(notifData)
        if (!key)
            return null

        for (var i = 0; i < popups.length; i++) {
            if (popups[i] && !popups[i].closed && _notifDedupKey(popups[i]) === key)
                return popups[i]
        }
        return null
    }

    function _addPopup(notifData) {
        var duplicate = _findDuplicatePopup(notifData)
        if (duplicate) {
            MatusLogger.log("Notif", "Duplicate popup, restarting timer for " + notifData.displayAppName)
            duplicate.restartTimer()
            var dupIdx = popups.indexOf(duplicate)
            if (dupIdx > 0) {
                var newP = popups.slice()
                newP.splice(dupIdx, 1)
                popups = [duplicate].concat(newP)
                _updatePopupTimers()
            }
            notifData.dismiss()
            return
        }

        if (_addGateBusy) {
            _pendingQueue.push(notifData)
            return
        }

        notifData.popup = true
        lastPopupTick = 0
        notifData.popupExpired.connect(function () {
            root.dismissPopup(notifData)
        })
        notifData.closeRequested.connect(function () {
            root.dismissPopup(notifData)
        })
        popups = [notifData].concat(popups)
        popupAdded(notifData)
        _updatePopupTimers()

        _addGateBusy = true
        addGateTimer.start()
    }

    function _processPendingQueue() {
        _addGateBusy = false
        while (_pendingQueue.length > 0) {
            var next = _pendingQueue.shift()
            _addPopup(next)
            // _addPopup sets _addGateBusy=true only when it actually adds a popup.
            // If it returned via the duplicate branch, the gate stays false and we
            // keep draining until the queue empties or a real popup is added.
            if (_addGateBusy)
                return
        }
    }

    function _removeFromPopups(notifData) {
        var idx = popups.indexOf(notifData)
        if (idx !== -1) {
            var newPopups = popups.slice()
            newPopups.splice(idx, 1)
            popups = newPopups
            // Toast window is destroy-on-close: it can die mid-hover with the
            // pause still set and never resume. Clear on empty or every future
            // popup would spawn with its countdown frozen.
            if (popups.length === 0)
                setPopupsPaused(false)
            else
                _updatePopupTimers()
        }
    }

    function _dismissAllPopups() {
        var toDismiss = popups.slice()
        for (var i = 0; i < toDismiss.length; i++)
            dismissPopup(toDismiss[i])
    }

    function _enforceActiveCap() {
        while (notifications.length > maxActiveCount) {
            var removed = false
            for (var i = notifications.length - 1; i >= 0; i--) {
                var candidate = notifications[i]
                if (candidate && !candidate.popup) {
                    _removeFromList(candidate)
                    removed = true
                    break
                }
            }
            if (!removed)
                break
        }
    }

    function _removeFromList(notifData) {
        var idx = notifications.indexOf(notifData)
        if (idx !== -1) {
            var newList = notifications.slice()
            newList.splice(idx, 1)
            notifications = newList
            notificationRemoved(notifData)
        }
        _removeFromPopups(notifData)
        // Purge from the add-gate queue too, or the drain would pop a closed
        // (soon destroyed) wrapper and read dead bindings off it.
        var qIdx = _pendingQueue.indexOf(notifData)
        if (qIdx !== -1) {
            var newQueue = _pendingQueue.slice()
            newQueue.splice(qIdx, 1)
            _pendingQueue = newQueue
        }
        // Reclaim the wrapper — QML never GCs parented QObjects. dismiss()
        // first: the dedup path splices unclosed entries, and quickshell never
        // times tracked notifications out itself (the sending app would wait
        // forever for NotificationClosed). Destroy is deferred so
        // exit-animating cards finish reading notifData bindings.
        notifData.dismiss()
        notifData.scheduleDestroy()
    }

    function _historySnapshot(notifData) {
        // Field names mirror NotifData so NotificationGroupedCard consumes both shapes.
        // Image points to persistent disk cache path (or original file url) so history preserves image previews.
        var img = ""
        if (notifData.cachedImagePath)
            img = notifData.cachedImagePath.startsWith("file://") ? notifData.cachedImagePath : ("file://" + notifData.cachedImagePath)
        else if (notifData.resolvedImage)
            img = notifData.resolvedImage
        else if (notifData.image)
            img = notifData.image

        return {
            "notifId": "h" + Date.now() + "_" + (_historySeq++),
            "summary": notifData.summary,
            "body": notifData.body,
            "appName": notifData.appName,
            "appIcon": notifData.appIcon,
            "image": img,
            "urgency": notifData.urgency,
            "timestamp": notifData.createdAt,
            "displayAppName": notifData.displayAppName,
            "actions": []
        }
    }

    function _addToHistory(notifData) {
        var snap = root._historySnapshot(notifData)
        // Notifications can arrive during scene (re)build before the async
        // FileView load completes — buffer them or the first save would
        // overwrite the file with an empty base.
        if (!historyLoaded) {
            _pendingHistory = [snap].concat(_pendingHistory)
            return
        }
        var pruned = historyList.length >= historyMaxEntries
        historyList = [snap].concat(historyList).slice(0, historyMaxEntries)
        _saveHistory()
        if (pruned)
            cleanupOrphanImages()
    }

    function _flushPendingHistory() {
        if (!historyLoaded || _pendingHistory.length === 0)
            return
        historyList = _pendingHistory.concat(historyList).slice(0, historyMaxEntries)
        _pendingHistory = []
        _saveHistory()
    }

    function _saveHistory() {
        historySaveTimer.restart()
    }

    function _loadHistory() {
        historyList = (historyAdapter.notifications || []).map(function (entry) {
            if (entry && entry.image && entry.image.startsWith("image://qsimage/"))
                return Object.assign({}, entry, {
                    "image": ""
                })
            return entry
        })
        historyLoaded = true
        MatusLogger.log("Notif", "History loaded: " + historyList.length + " entries")
        _flushPendingHistory()
        cleanupOrphanImages()
    }

    // Renders a provider image URL (image://qsimage/...)
    // dummy-image approach: load into a pixel-invisible Image inside
    // this always-mapped window, grabToImage, saveToFile, then hand the file path back
    function cacheProviderImage(sourceUrl, targetPath, onSaved) {
        if (!sourceUrl || !targetPath)
            return
        for (var i = 0; i < imageCacheQueue.length; i++) {
            if (imageCacheQueue[i].source === sourceUrl || imageCacheQueue[i].target === targetPath)
                return
        }
        if (imageCacheBusy && (grabTargetPath === targetPath || (grabImage.source && grabImage.source.toString() === sourceUrl)))
            return
        imageCacheQueue.push({
            "source": sourceUrl,
            "target": targetPath,
            "onSaved": onSaved
        })
        processImageCacheQueue()
    }

    function processImageCacheQueue() {
        if (imageCacheBusy || imageCacheQueue.length === 0)
            return
        var job = imageCacheQueue.shift()
        imageCacheBusy = true
        imageCacheJobId++
        grabTargetPath = job.target
        grabSavedCallback = job.onSaved
        grabWatchdog.restart()
        grabImage.source = job.source
    }

    function finishImageCache(ok, jobId) {
        if (!imageCacheBusy || (jobId !== undefined && jobId !== imageCacheJobId))
            return
        grabWatchdog.stop()
        var saved = ok ? grabTargetPath : ""
        var callback = grabSavedCallback
        imageCacheBusy = false
        grabTargetPath = ""
        grabSavedCallback = null
        grabImage.source = ""
        if (callback)
            callback(saved)
        processImageCacheQueue()
    }

    // Swap a history entry's dead image://qsimage reference for the freshly cached file.
    // Provider URLs are globally unique per image handle, so URL equality is a precise match.
    function noteImageCached(sourceUrl, cachedFileUrl) {
        var changed = false
        function patchEntry(entry) {
            if (entry && entry.image === sourceUrl) {
                changed = true
                return Object.assign({}, entry, {
                    "image": cachedFileUrl
                })
            }
            return entry
        }
        var newHistory = historyList.map(patchEntry)
        var newPending = _pendingHistory.map(patchEntry)
        if (!changed)
            return
        historyList = newHistory
        _pendingHistory = newPending
        MatusLogger.log("Notif", "History image cached: " + cachedFileUrl)
        if (historyLoaded)
            _saveHistory()
        cleanupOrphanImages()
    }

    // Cache files exist only to back history image previews, anything not
    // mapped in notification_history.json is garbage. Runs after every history
    // write (prune/remove/clear) and once after boot load.
    function cleanupOrphanImages() {
        var keepMap = {}
        var sources = [historyList, _pendingHistory, popups, notifications]
        for (var s = 0; s < sources.length; s++) {
            var list = sources[s] || []
            for (var i = 0; i < list.length; i++) {
                var entry = list[i]
                if (!entry)
                    continue
                var img = (entry.cachedImagePath || entry.image || "").toString()
                if (img.startsWith("file://"))
                    img = img.substring(7)
                if (img.startsWith(imageCacheDir + "/")) {
                    var filename = img.substring(imageCacheDir.length + 1)
                    if (filename)
                        keepMap[filename] = true
                }
            }
        }
        var keep = Object.keys(keepMap)
        // Never sweep the file currently being written by an in-flight cache job
        if (imageCacheBusy && grabTargetPath)
            keep.push(grabTargetPath.substring(imageCacheDir.length + 1))
        var args = ["find", imageCacheDir, "-type", "f"]
        for (var j = 0; j < keep.length; j++)
            args.push("!", "-name", keep[j])
        args.push("-delete")
        Quickshell.execDetached(args)
    }

    function _dedupInList(notifData) {
        var key = _notifDedupKey(notifData)
        if (!key)
            return
        for (var i = 0; i < notifications.length; i++) {
            if (notifications[i] && notifications[i] !== notifData && !notifications[i].closed && _notifDedupKey(notifications[i]) === key) {
                _removeFromList(notifications[i])
                return
            }
        }
    }

    onDndEnabledChanged: {
        MatusConfig.appearance.dndEnabled = dndEnabled
        MatusLogger.log("Notif", "DND " + (dndEnabled ? "enabled" : "disabled"))
        if (dndEnabled)
            _dismissAllPopups()
    }

    onFullscreenActiveChanged: {
        MatusLogger.log("Notif", "Fullscreen active: " + fullscreenActive)
        if (fullscreenActive && !MatusConfig.appearance.notifFullscreenPopups) {
            MatusLogger.log("Notif", "Fullscreen entered, suppressing popups")
            _dismissAllPopups()
        }
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", imageCacheDir])
        MatusLogger.log("Notif", "Notification service started")
    }

    Timer {
        id: addGateTimer

        interval: 80
        onTriggered: root._processPendingQueue()
    }

    // Centralized countdown timer: replaces per-notification timers with a single 100ms tick
    Timer {
        id: popupCountdownTimer

        interval: 100
        repeat: true
        running: root.popups.length > 0 && !root.popupsPaused
        onTriggered: {
            var now = Date.now()
            var delta = root.lastPopupTick > 0 ? (now - root.lastPopupTick) : interval
            root.lastPopupTick = now

            var count = Math.min(root.popups.length, root.maxPopupCount)
            for (var i = 0; i < count; i++) {
                var p = root.popups[i]
                if (!p || p.closed || p.timerPaused || p.effectiveTimeout <= 0)
                    continue
                p.remainingTime -= delta
                if (p.remainingTime <= 0) {
                    p.remainingTime = 0
                    p.popup = false
                    p.popupExpired()
                }
            }
        }
    }

    // Coalesces history writes — one burst of notifications = one disk write
    Timer {
        id: historySaveTimer

        interval: 200
        onTriggered: {
            if (!root.historyLoaded)
                return
            historyAdapter.notifications = root.historyList
            historyFileView.writeAdapter()
            MatusLogger.log("Notif", "History saved: " + root.historyList.length + " entries")
        }
    }

    // Sole writer is this shell no watchChanges, avoiding the hot-reload
    // parse-wipe gotcha entirely (gotchas.md §3)
    FileView {
        id: historyFileView

        path: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matushell/notification_history.json"
        onLoaded: root._loadHistory()
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound)
                historyFileView.writeAdapter()
            root.historyLoaded = true
            root._flushPendingHistory()
        }

        JsonAdapter {
            id: historyAdapter

            property var notifications: []
        }
    }

    QtObject {
        id: _internal

        property bool dndEnabled: MatusConfig.appearance.dndEnabled
    }

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: function (notif) {
            notif.tracked = true

            var notifData = notifDataComp.createObject(root, {
                "notification": notif
            })

            notifData.closeRequested.connect(function () {
                root._removeFromList(notifData)
            })

            notifications = [notifData].concat(notifications)
            _enforceActiveCap()
            notificationAdded(notifData)

            // History records regardless of DND/popup gating — only transients skip
            if (!notifData.isTransient)
                _addToHistory(notifData)

            if (!notifData.isTransient && root.shouldShowPopup(notifData.urgency)) {
                root._addPopup(notifData)
            } else if (!notifData.isTransient) {
                root._dedupInList(notifData)
            }
        }
    }

    Component {
        id: notifDataComp

        NotifData {}
    }

    Component {
        id: actionProcessComp

        NotifActionProcess {}
    }

    // Pixel-invisible grab surface for provider image caching: mapped so grabToImage has a
    // render context, empty input mask so it never intercepts pointers, transparent content
    PanelWindow {
        id: imageGrabWindow

        color: "transparent"
        implicitWidth: 128
        implicitHeight: 128
        mask: Region {}
        WlrLayershell.namespace: "matushell:notifimagecache"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.exclusiveZone: -1

        Image {
            id: grabImage

            x: -9999
            y: -9999
            width: 128
            height: 128
            cache: false
            asynchronous: false
            fillMode: Image.PreserveAspectCrop

            onStatusChanged: {
                if (status === Image.Error) {
                    MatusLogger.warn("Notif", "Image grab failed for " + root.grabTargetPath)
                    root.finishImageCache(false, root.imageCacheJobId)
                    return
                }
                if (status !== Image.Ready)
                    return
                var jobId = root.imageCacheJobId
                var target = root.grabTargetPath
                grabImage.grabToImage(function (result) {
                    if (jobId !== root.imageCacheJobId || !root.imageCacheBusy)
                        return
                    var ok = result !== null && result.saveToFile(target)
                    if (!ok)
                        MatusLogger.warn("Notif", "Failed to save cached image " + target)
                    root.finishImageCache(ok, jobId)
                })
            }
        }
    }

    // Fails one cache job if its image never loads or the grab never completes,
    // so the queue cannot wedge on a dead provider handle
    Timer {
        id: grabWatchdog

        interval: 5000
        onTriggered: {
            MatusLogger.warn("Notif", "Image cache timed out for " + root.grabTargetPath)
            root.finishImageCache(false, root.imageCacheJobId)
        }
    }

    Connections {
        function onDndEnabledChanged() {
            _internal.dndEnabled = MatusConfig.appearance.dndEnabled
        }

        target: MatusConfig.appearance
    }
}
