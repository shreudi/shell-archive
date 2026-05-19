pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs.Core

Item {
    id: root

    property var notifications: []
    property var popups: []

    readonly property int notificationCount: {
        var count = 0;
        for (var i = 0; i < notifications.length; i++) {
            if (!notifications[i].closed)
                count++;

        }
        return count;
    }

    readonly property int unreadCount: notificationCount

    readonly property alias dndEnabled: _internal.dndEnabled

    readonly property int maxVisiblePopups: 5

    signal notificationAdded(var notifData)
    signal notificationRemoved(var notifData)
    signal popupAdded(var notifData)
    signal popupRemoved(var notifData)

    QtObject {
        id: _internal

        property bool dndEnabled: MatusConfig.dndEnabled
    }

    onDndEnabledChanged: {
        MatusConfig.dndEnabled = dndEnabled;
        MatusLogger.log("Notif", "DND " + (dndEnabled ? "enabled" : "disabled"));
        if (dndEnabled) {
            _dismissAllPopups();
        }
    }

    function shouldShowPopup(urgency) {
        if (urgency === NotificationUrgency.Critical)
            return true;
        if (_internal.dndEnabled)
            return false;

        return true;
    }

    function toggleDnd() {
        _internal.dndEnabled = !_internal.dndEnabled;
    }

    function dismissNotification(notifData) {
        notifData.dismiss();
        _removeFromList(notifData);
    }

    function clearAll() {
        MatusLogger.log("Notif", "Clearing all notifications");
        var toRemove = notifications.slice();
        for (var i = 0; i < toRemove.length; i++) {
            if (!toRemove[i].closed)
                toRemove[i].dismiss();

        }
        notifications = [];
        _dismissAllPopups();
    }

    function dismissPopup(notifData) {
        notifData.popup = false;
        _removeFromPopups(notifData);
        popupRemoved(notifData);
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

            notifications = [notifData].concat(notifications);
            notificationAdded(notifData);

            if (!notifData.transient && root.shouldShowPopup(notifData.urgency)) {
                root._addPopup(notifData);
            }
        }
    }

    Component {
        id: notifDataComp

        NotifData {}
    }

    function _addPopup(notifData) {
        if (popups.length >= maxVisiblePopups) {
            var oldest = null;
            for (var i = popups.length - 1; i >= 0; i--) {
                if (!popups[i].isCritical) {
                    oldest = popups[i];
                    break;
                }
            }
            if (oldest) {
                dismissPopup(oldest);
            } else {
                dismissPopup(popups[popups.length - 1]);
            }
        }

        notifData.popup = true;
        popups = [notifData].concat(popups);
        popupAdded(notifData);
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
        for (var i = 0; i < popups.length; i++) {
            popups[i].popup = false;
        }
        popups = [];
    }

    function _removeFromList(notifData) {
        var idx = notifications.indexOf(notifData);
        if (idx !== -1) {
            var newList = notifications.slice();
            newList.splice(idx, 1);
            notifications = newList;
            notificationRemoved(notifData);
        }

        _removeFromPopups(notifData);
    }

    Connections {
        target: MatusConfig

        function onDndEnabledChanged() {
            _internal.dndEnabled = MatusConfig.dndEnabled;
        }
    }

    Component.onCompleted: {
        MatusLogger.log("Notif", "Notification service started");
    }
}
