pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

// Alarm service: standalone alarms with persistent JSON storage, scheduled
// firing timer, audio alerts, and notifications.
Item {
    id: root

    // --- Public API ---
    property var alarms: []
    property string alarmState: "" // "" | "ringing" | "snoozed"
    property var pendingAlarm: null
    property string snoozeUntil: ""

    readonly property bool ringing: alarmState === "ringing"
    readonly property bool snoozed: alarmState === "snoozed"
    readonly property string storagePath: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "") + "/matushell/alarms.json"

    // --- Local State ---
    property var scheduledTarget: null
    property date nowDate: new Date()

    // --- Functions ---
    function save() {
        alarmFile.setText(JSON.stringify({
            "version": 1,
            "alarms": root.alarms
        }, null, 2));
    }

    function addAlarm(alarm) {
        root.alarms = [...root.alarms, alarm];
        save();
        MatusLogger.log("Alarm", "Added alarm at " + alarm.time);
    }

    function updateAlarm(id, updatedFields) {
        root.alarms = root.alarms.map(a => a.id === id ? Object.assign({}, a, updatedFields) : a);
        save();
        MatusLogger.log("Alarm", "Updated alarm " + id);
    }

    function deleteAlarm(id) {
        root.alarms = root.alarms.filter(a => a.id !== id);
        save();
        MatusLogger.log("Alarm", "Deleted alarm " + id);
    }

    function toggleAlarm(id) {
        const a = root.alarms.find(x => x.id === id);
        if (!a)
            return;
        updateAlarm(id, {
            "enabled": !a.enabled,
            "lastFiredKey": ""
        });
    }

    function nextRingDate(alarm, from) {
        const now = from || new Date();
        const parts = String(alarm.time || "07:00").split(":").map(Number);
        for (let i = 0; i < 8; i++) {
            const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i, parts[0] || 0, parts[1] || 0, 0, 0);
            if (d.getTime() <= now.getTime())
                continue;
            // Days are Mon-based (0=Mon..6=Sun); Date.getDay() is Sun-based (0=Sun..6=Sat)
            if (alarm.days && alarm.days.length > 0 && !alarm.days.includes((d.getDay() + 6) % 7))
                continue;
            const key = Qt.formatDate(d, "yyyy-MM-dd") + " " + Qt.formatTime(d, "HH:mm");
            if (alarm.lastFiredKey && alarm.lastFiredKey === key)
                continue;
            return d;
        }
        return null;
    }

    function scheduleNext() {
        let best = null;
        for (let i = 0; i < root.alarms.length; i++) {
            if (!root.alarms[i].enabled)
                continue;
            const d = root.nextRingDate(root.alarms[i], new Date());
            if (d !== null && (best === null || d < best))
                best = d;
        }
        root.scheduledTarget = best;
        if (best === null) {
            fireTimer.running = false;
            return;
        }
        const delay = Math.max(250, best.getTime() - Date.now());
        fireTimer.interval = delay;
        fireTimer.restart();
    }

    function ring(alarm) {
        root.pendingAlarm = alarm || null;
        root.alarmState = "ringing";
        root.snoozeUntil = "";

        const label = alarm && alarm.label ? alarm.label : "Alarm";
        const timeStr = alarm && alarm.time ? alarm.time : "";

        Quickshell.execDetached(["bash", "-c", "paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga 2>/dev/null || pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga 2>/dev/null || true"]);
        Quickshell.execDetached(["notify-send", "-a", "Matushell", "-u", "critical", "-i", "access_alarms", label, timeStr]);
        autoStopTimer.restart();
        MatusLogger.log("Alarm", "Ringing alarm: " + label + " (" + timeStr + ")");
    }

    function stop() {
        snoozeTimer.stop();
        autoStopTimer.stop();
        root.pendingAlarm = null;
        root.alarmState = "";
        root.snoozeUntil = "";
        MatusLogger.log("Alarm", "Stopped alarm");
    }

    function snooze(minutes) {
        const mins = minutes > 0 ? minutes : 5;
        const until = new Date(Date.now() + mins * 60000);
        root.snoozeUntil = Qt.formatTime(until, "HH:mm");
        autoStopTimer.stop();
        root.alarmState = "snoozed";
        snoozeTimer.interval = mins * 60000;
        snoozeTimer.restart();
        MatusLogger.log("Alarm", "Snoozed alarm until " + root.snoozeUntil);
    }

    function daysSummary(days) {
        if (!days || days.length === 0)
            return "Once";
        if (days.length === 7)
            return "Every day";
        const sorted = [...days].sort((a, b) => a - b);
        if (sorted.join(",") === "0,1,2,3,4")
            return "Weekdays";
        if (sorted.join(",") === "5,6")
            return "Weekend";
        const dayLetters = ["M", "T", "W", "T", "F", "S", "S"];
        return sorted.map(d => dayLetters[d]).join(" ");
    }

    onAlarmsChanged: scheduleNext()

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", storagePath.substring(0, storagePath.lastIndexOf("/"))]);
        alarmFile.reload();
    }

    Timer {
        id: fireTimer

        interval: 60000
        repeat: false
        running: false
        onTriggered: {
            if (root.scheduledTarget !== null && !root.ringing) {
                const target = root.scheduledTarget;
                const remaining = target.getTime() - Date.now();
                if (remaining > 50) {
                    fireTimer.interval = Math.max(remaining, 50);
                    fireTimer.restart();
                    return;
                }
                const timeStr = Qt.formatTime(target, "HH:mm");
                const key = Qt.formatDate(target, "yyyy-MM-dd") + " " + timeStr;

                for (let i = 0; i < root.alarms.length; i++) {
                    const a = root.alarms[i];
                    if (!a.enabled || a.time !== timeStr)
                        continue;
                    if (a.days && a.days.length > 0 && !a.days.includes((target.getDay() + 6) % 7))
                        continue;
                    if (a.lastFiredKey === key)
                        continue;

                    const isOneShot = !a.days || a.days.length === 0;
                    updateAlarm(a.id, {
                        "lastFiredKey": key,
                        "enabled": isOneShot ? false : a.enabled
                    });
                    root.ring(a);
                    break;
                }
            }
            root.scheduleNext();
        }
    }

    Timer {
        id: snoozeTimer

        interval: 300000
        repeat: false
        onTriggered: root.ring(root.pendingAlarm)
    }

    Timer {
        id: autoStopTimer

        interval: 300000 // 5 minutes max ring
        repeat: false
        onTriggered: root.stop()
    }

    Timer {
        id: minuteTick

        interval: 30000
        repeat: true
        running: true
        onTriggered: root.nowDate = new Date()
    }

    FileView {
        id: alarmFile

        path: root.storagePath
        watchChanges: false
        printErrors: false
        blockWrites: true
        onLoaded: {
            try {
                const content = alarmFile.text();
                if (content && content.trim() !== "") {
                    const parsed = JSON.parse(content);
                    if (Array.isArray(parsed)) {
                        root.alarms = parsed;
                    } else if (parsed && Array.isArray(parsed.alarms)) {
                        root.alarms = parsed.alarms;
                    }
                }
            } catch (e) {
                MatusLogger.warn("Alarm", "Failed to parse alarms.json: " + e);
            }
        }
        onLoadFailed: {
            Quickshell.execDetached(["mkdir", "-p", storagePath.substring(0, storagePath.lastIndexOf("/"))]);
            alarmFile.setText(JSON.stringify({
                "version": 1,
                "alarms": []
            }, null, 2));
            alarmFile.reload();
        }
    }
}
