pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs.Core

QtObject {
    id: root

    required property Notification notification

    readonly property uint notifId: notification.id
    property string summary: notification.summary
    property string body: notification.body
    property string appName: notification.appName
    property string appIcon: notification.appIcon
    property string image: notification.image
    property int urgency: notification.urgency
    property real expireTimeout: notification.expireTimeout
    property var actions: notification.actions
    property bool hasActionIcons: notification.hasActionIcons
    property bool resident: notification.resident
    property bool transient: notification.transient
    property var hints: notification.hints
    property bool closed: false
    property bool popup: false

    readonly property bool isCritical: urgency === NotificationUrgency.Critical
    readonly property bool isLow: urgency === NotificationUrgency.Low
    readonly property string displayAppName: appName || "Unknown"
    readonly property int effectiveTimeout: {
        if (expireTimeout === 0)
            return 0;
        if (expireTimeout > 0)
            return expireTimeout * 1000;
        return 5000;
    }

    signal popupExpired()
    signal closeRequested()

    function dismiss() {
        if (!closed) {
            notification.dismiss();
            closed = true;
        }
    }

    function expire() {
        if (!closed) {
            notification.expire();
            closed = true;
        }
    }

    function invokeAction(index) {
        if (index >= 0 && index < actions.length)
            actions[index].invoke();
    }

    function pauseTimer() {
        expireTimer.stop();
    }

    function resumeTimer() {
        if (root.popup && !root.closed && root.effectiveTimeout !== 0)
            expireTimer.start();
    }

    Timer {
        id: expireTimer

        interval: root.effectiveTimeout > 0 ? root.effectiveTimeout : 5000
        running: root.popup && !root.closed && root.effectiveTimeout !== 0
        onTriggered: {
            root.popup = false;
            root.popupExpired();
        }
    }

    Connections {
        target: root.notification

        function onSummaryChanged() {
            root.summary = target.summary;
        }

        function onBodyChanged() {
            root.body = target.body;
        }

        function onAppNameChanged() {
            root.appName = target.appName;
        }

        function onAppIconChanged() {
            root.appIcon = target.appIcon;
        }

        function onImageChanged() {
            root.image = target.image;
        }

        function onUrgencyChanged() {
            root.urgency = target.urgency;
        }

        function onExpireTimeoutChanged() {
            root.expireTimeout = target.expireTimeout;
        }

        function onActionsChanged() {
            root.actions = target.actions;
        }

        function onHasActionIconsChanged() {
            root.hasActionIcons = target.hasActionIcons;
        }

        function onResidentChanged() {
            root.resident = target.resident;
        }

        function onTransientChanged() {
            root.transient = target.transient;
        }

        function onHintsChanged() {
            root.hints = target.hints;
        }

        function onClosed() {
            root.closed = true;
            root.popup = false;
            root.closeRequested();
        }
    }

    Component.onCompleted: {
        MatusLogger.log("Notif", "New notification: " + root.summary + " from " + root.displayAppName);
    }
}
