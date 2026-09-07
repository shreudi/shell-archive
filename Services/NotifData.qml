pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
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
    // Wall-clock creation time (epoch ms) — feeds history snapshots
    readonly property real createdAt: Date.now()
    property int remainingTime: effectiveTimeout
    property bool timerPaused: false
    // Wall-clock reference for drift-free countdown. Reset to 0 on pause/resume so the
    // first tick after a gap uses the nominal interval instead of the real elapsed time.
    property real _lastTick: 0
    readonly property real timeoutProgress: effectiveTimeout > 0 ? (remainingTime / effectiveTimeout) : 1.0
    readonly property bool isCritical: urgency === NotificationUrgency.Critical
    readonly property bool isLow: urgency === NotificationUrgency.Low
    readonly property string displayAppName: appName || "Unknown"

    // --- Image & Persistence Cache ---
    property string cachedImagePath: ""
    readonly property string cacheDir: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "") + "/matushell/notif-images"
    readonly property bool appIconIsPath: (appIcon.startsWith("/") || appIcon.startsWith("file://") || appIcon.includes("/"))
    readonly property string rawImage: {
        var candidate = image || (appIconIsPath ? appIcon : "");
        return normalizeImageSource(candidate);
    }
    readonly property string resolvedAppIconName: appIconIsPath ? "" : appIcon
    readonly property bool hasImage: {
        const raw = rawImage || cachedImagePath || "";
        if (!raw)
            return false;
        return raw.startsWith("/") || raw.startsWith("file://") || raw.startsWith("qsimage://") || raw.startsWith("http://") || raw.startsWith("https://");
    }
    readonly property string resolvedImage: {
        const raw = rawImage || cachedImagePath || "";
        if (!raw)
            return "";
        if (raw.startsWith("/") && !raw.startsWith("file://"))
            return "file://" + raw;
        return raw;
    }

    // Raw fdo-spec milliseconds passed through by Quickshell (its "seconds" doc
    // is wrong — notification.cpp stores the DBus value unchanged); -1 = default
    // hint → ours is 5s, 0 = never expire
    readonly property int effectiveTimeout: {
        if (expireTimeout === 0)
            return 0;
        if (expireTimeout > 0)
            return expireTimeout;
        return 5000;
    }

    signal popupExpired
    signal closeRequested

    function normalizeImageSource(src) {
        if (!src)
            return "";
        var s = src.toString();
        if (s.startsWith("image://icon/")) {
            var sub = s.substring(13);
            if (sub.startsWith("/") || sub.includes("/"))
                return sub.startsWith("/") ? sub : "/" + sub;
        }
        return s;
    }

    function generateHash(str) {
        if (!str)
            return "";
        var hash = 5381;
        for (var i = 0; i < str.length; i++) {
            hash = ((hash << 5) + hash) + str.charCodeAt(i);
            hash = hash & 0x7FFFFFFF;
        }
        return hash.toString(16).padStart(8, "0");
    }

    function cacheNotificationImage() {
        if (!rawImage || !hasImage)
            return;
        if (rawImage.includes("/matushell/notif-images/")) {
            cachedImagePath = rawImage;
            return;
        }

        var hash = generateHash(appName + "_" + summary + "_" + notifId + "_" + rawImage);
        var targetFile = cacheDir + "/" + hash + ".png";
        cachedImagePath = targetFile;

        if (rawImage.startsWith("/") || rawImage.startsWith("file://")) {
            var src = rawImage.startsWith("file://") ? rawImage.substring(7) : rawImage;
            Quickshell.execDetached(["bash", "-c", "mkdir -p '" + cacheDir + "' && cp -f '" + src + "' '" + targetFile + "'"]);
        } else if (rawImage.startsWith("qsimage://")) {
            dummyImageLoader.active = true;
        }
    }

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
        root._lastTick = 0;
    }

    function resumeTimer() {
        root.timerPaused = false;
        // Reset _lastTick so the first post-pause tick doesn't count the paused interval.
        root._lastTick = 0;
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

    onImageChanged: {
        cacheNotificationImage();
    }

    Component.onCompleted: {
        cacheNotificationImage();
        MatusLogger.log("Notif", "New notification: " + root.summary + " from " + root.displayAppName);
    }

    Loader {
        id: dummyImageLoader

        active: false
        asynchronous: true
        sourceComponent: Item {
            width: 128
            height: 128
            visible: false

            Image {
                id: dummyImg

                anchors.fill: parent
                source: root.rawImage
                asynchronous: true
                onStatusChanged: {
                    if (status === Image.Ready) {
                        var hash = root.generateHash(root.appName + "_" + root.summary + "_" + root.notifId + "_" + root.rawImage);
                        var targetFile = root.cacheDir + "/" + hash + ".png";
                        Quickshell.execDetached(["mkdir", "-p", root.cacheDir]);
                        dummyImg.grabToImage(function (res) {
                            res.saveToFile(targetFile);
                            root.cachedImagePath = targetFile;
                            dummyImageLoader.active = false;
                        });
                    }
                }
            }
        }
    }

    Timer {
        id: expireTimer

        interval: 100
        repeat: true
        running: root.popup && !root.closed && root.effectiveTimeout > 0 && root.remainingTime > 0 && !root.timerPaused
        onTriggered: {
            // Use wall-clock deltas instead of fixed 16ms to avoid Timer drift
            // accumulating over the notification's lifetime.
            var now = Date.now();
            var delta = root._lastTick > 0 ? now - root._lastTick : interval;
            root._lastTick = now;
            root.remainingTime -= delta;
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
            root.cacheNotificationImage();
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
