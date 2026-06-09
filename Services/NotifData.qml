pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs.Core

Item {
    id: root

    required property Notification notification

    readonly property int notifId: notification ? notification.id : 0
    property string summary: notification ? notification.summary : ""
    property string body: notification ? notification.body : ""
    property string appName: notification ? notification.appName : ""
    property string appIcon: notification ? notification.appIcon : ""
    property string image: notification ? notification.image : ""
    property int urgency: notification ? notification.urgency : 1
    property real expireTimeout: notification ? notification.expireTimeout : -1
    property var actions: notification ? notification.actions : []
    property bool hasActionIcons: notification ? notification.hasActionIcons : false
    property bool resident: notification ? notification.resident : false
    property bool isTransient: notification ? notification.transient : false
    property var hints: notification ? notification.hints : ({})
    property bool closed: false
    property bool popup: false
    property int remainingTime: effectiveTimeout
    property bool timerPaused: false
    readonly property real timeoutProgress: effectiveTimeout > 0 ? (remainingTime / effectiveTimeout) : 1.0
    readonly property bool isCritical: urgency === NotificationUrgency.Critical
    readonly property bool isLow: urgency === NotificationUrgency.Low
    readonly property string displayAppName: appName || "Unknown"
    // expireTimeout is in seconds (from Quickshell), Timer.interval needs milliseconds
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
            if (notification)
                notification.dismiss();
            closed = true;
        }
    }

    function expire() {
        if (!closed) {
            if (notification)
                notification.expire();
            closed = true;
        }
    }

    function invokeAction(index) {
        if (index >= 0 && index < actions.length)
            actions[index].invoke();
    }

    function pauseTimer() {
        root.timerPaused = true;
    }

    function resumeTimer() {
        root.timerPaused = false;
    }

    onPopupChanged: {
        if (popup) {
            remainingTime = effectiveTimeout;
            timerPaused = false;
        }
    }

    onEffectiveTimeoutChanged: {
        remainingTime = effectiveTimeout;
    }

    Component.onCompleted: {
        MatusLogger.log("Notif", "New notification: " + root.summary + " from " + root.displayAppName);
    }

    Timer {
        id: expireTimer

        interval: 16
        repeat: true
        running: root.popup && !root.closed && root.effectiveTimeout > 0 && root.remainingTime > 0 && !root.timerPaused
        onTriggered: {
            root.remainingTime -= 16;
            if (root.remainingTime <= 0) {
                root.remainingTime = 0;
                root.popup = false;
                root.popupExpired();
            }
        }
    }

    Connections {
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
            root.isTransient = target.transient;
        }

        function onHintsChanged() {
            root.hints = target.hints;
        }

        function onClosed() {
            root.closed = true;
            root.popup = false;
            root.closeRequested();
        }

        target: root.notification
        enabled: !!root.notification
    }
}
