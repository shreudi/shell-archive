pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.Core

Item {
    id: root

    property var notifications: []
    property var popups: []
    property bool _addGateBusy: false
    property var _pendingQueue: []
    property int notificationCount: 0
    readonly property int unreadCount: notificationCount
    readonly property alias dndEnabled: _internal.dndEnabled
    readonly property bool fullscreenActive: Hyprland.focusedWorkspace?.hasFullscreen ?? false

    signal notificationAdded(var notifData)
    signal notificationRemoved(var notifData)
    signal popupAdded(var notifData)
    signal popupRemoved(var notifData)
    signal closeListRequested()

    function _recalcCount() {
        var count = 0;
        for (var i = 0; i < notifications.length; i++) {
            if (!notifications[i].closed)
                count++;
        }
        notificationCount = count;
    }

    function shouldShowPopup(urgency) {
        if (urgency === NotificationUrgency.Critical)
            return true;
        if (_internal.dndEnabled)
            return false;
        if (!MatusConfig.notifFullscreenPopups && fullscreenActive)
            return false;
        return true;
    }

    function toggleDnd() {
        _internal.dndEnabled = !_internal.dndEnabled;
    }

    function dismissNotification(notifData) {
        if (notifData)
            notifData.dismiss();
        _removeFromList(notifData);
    }

    function clearAll() {
        MatusLogger.log("Notif", "Clearing all notifications");
        var toRemove = notifications.slice();
        for (var i = 0; i < toRemove.length; i++) {
            if (toRemove[i] && !toRemove[i].closed)
                toRemove[i].dismiss();
        }
        notifications = [];
        notificationCount = 0;
        _dismissAllPopups();
    }

    function dismissPopup(notifData) {
        if (!notifData)
            return;

        notifData.popup = false;
        _removeFromPopups(notifData);
        popupRemoved(notifData);
    }

    function _notifDedupKey(nd) {
        if (!nd)
            return "";

        var app = (nd.appName || "").toString();
        var summary = (nd.summary || "").toString();
        var body = (nd.body || "").toString();
        var urgency = nd.urgency;
        var icon = (nd.appIcon || "").toString();
        if (!app && !summary && !body)
            return "";

        return app + "\x00" + summary + "\x00" + body + "\x00" + urgency + "\x00" + icon;
    }

    function _findDuplicatePopup(notifData) {
        var key = _notifDedupKey(notifData);
        if (!key)
            return null;

        for (var i = 0; i < popups.length; i++) {
            if (popups[i] && !popups[i].closed && _notifDedupKey(popups[i]) === key)
                return popups[i];
        }
        return null;
    }

    function _addPopup(notifData) {
        var duplicate = _findDuplicatePopup(notifData);
        if (duplicate) {
            MatusLogger.log("Notif", "Duplicate popup, restarting timer for " + notifData.displayAppName);
            duplicate.resumeTimer();
            notifData.dismiss();
            return;
        }

        if (_addGateBusy) {
            _pendingQueue.push(notifData);
            return;
        }

        notifData.popup = true;
        popups = [notifData].concat(popups);
        popupAdded(notifData);

        _addGateBusy = true;
        addGateTimer.start();
    }

    function _processPendingQueue() {
        _addGateBusy = false;
        while (_pendingQueue.length > 0) {
            var next = _pendingQueue.shift();
            _addPopup(next);
            // _addPopup sets _addGateBusy=true only when it actually adds a popup.
            // If it returned via the duplicate branch, the gate stays false and we
            // keep draining until the queue empties or a real popup is added.
            if (_addGateBusy)
                return;
        }
    }

    function _removeFromPopups(notifData) {
        var idx = popups.indexOf(notifData);
        if (idx !== -1) {
            var newPopups = popups.slice();
            newPopups.splice(idx, 1);
            popups = newPopups;
        }
    }

    function _dismissAllPopups() {
        var toDismiss = popups.slice();
        for (var i = 0; i < toDismiss.length; i++)
            dismissPopup(toDismiss[i]);
    }

    function _removeFromList(notifData) {
        var idx = notifications.indexOf(notifData);
        if (idx !== -1) {
            var newList = notifications.slice();
            newList.splice(idx, 1);
            notifications = newList;
            notificationRemoved(notifData);
            _recalcCount();
        }
        _removeFromPopups(notifData);
    }

    function _dedupInList(notifData) {
        var key = _notifDedupKey(notifData);
        if (!key)
            return;

        for (var i = 0; i < notifications.length; i++) {
            if (notifications[i] && notifications[i] !== notifData && !notifications[i].closed && _notifDedupKey(notifications[i]) === key) {
                _removeFromList(notifications[i]);
                return;
            }
        }
    }

    onDndEnabledChanged: {
        MatusConfig.dndEnabled = dndEnabled;
        MatusLogger.log("Notif", "DND " + (dndEnabled ? "enabled" : "disabled"));
        if (dndEnabled)
            _dismissAllPopups();
    }

    onFullscreenActiveChanged: {
        MatusLogger.log("Notif", "Fullscreen active: " + fullscreenActive);
        if (fullscreenActive && !MatusConfig.notifFullscreenPopups) {
            MatusLogger.log("Notif", "Fullscreen entered, suppressing popups");
            _dismissAllPopups();
        }
    }

    Component.onCompleted: {
        MatusLogger.log("Notif", "Notification service started");
    }

    Timer {
        id: addGateTimer

        interval: 80
        onTriggered: root._processPendingQueue()
    }

    QtObject {
        id: _internal

        property bool dndEnabled: MatusConfig.dndEnabled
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
            notif.tracked = true;

            var notifData = notifDataComp.createObject(root, {
                "notification": notif
            });

            notifData.closeRequested.connect(function() {
                root._removeFromList(notifData);
            });

            notifications = [notifData].concat(notifications);
            notificationAdded(notifData);
            _recalcCount();

            if (!notifData.isTransient && root.shouldShowPopup(notifData.urgency)) {
                root._addPopup(notifData);
            } else if (!notifData.isTransient) {
                root._dedupInList(notifData);
            }
        }
    }

    Component {
        id: notifDataComp

        NotifData {}
    }

    Connections {
        function onDndEnabledChanged() {
            _internal.dndEnabled = MatusConfig.dndEnabled;
        }

        target: MatusConfig
    }
}
