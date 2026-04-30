pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.Common

Singleton {
    id: root

    property bool doNotDisturb: false

    readonly property int count: server.trackedNotifications.count
    readonly property var notifications: server.trackedNotifications

    signal notificationPosted(var notification)

    NotificationServer {
        id: server

        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true

        onNotification: notification => {
            if (root.doNotDisturb && notification.urgency !== NotificationUrgency.Critical) {
                notification.dismiss()
                return
            }
            notification.tracked = true
            root.notificationPosted(notification)
        }
    }

    function dismiss(notification) {
        if (notification)
            notification.dismiss()
    }

    function dismissAll() {
        const tracked = server.trackedNotifications
        for (let i = tracked.count - 1; i >= 0; i--) {
            const n = tracked.get(i)
            if (n) n.dismiss()
        }
    }

    function expire(notification) {
        if (notification)
            notification.expire()
    }

    function invokeAction(notification, actionIndex) {
        if (!notification) return
        const actions = notification.actions
        if (actions && actions.length > actionIndex)
            actions[actionIndex].invoke()
    }

    function toggleDoNotDisturb() {
        doNotDisturb = !doNotDisturb
    }
}
