import QtQuick
import Quickshell
import qs.Core
import qs.Services

Item {
    id: root

    required property var barWindow
    readonly property int popupWidth: 380
    readonly property int maxVisiblePopups: 4
    property var popupWindows: []
    property var pendingDestroys: []
    property int _seqCounter: 0

    function _topMargin() {
        if (!barWindow)
            return 0;

        return barWindow.implicitHeight + Theming.barPadding * 2;
    }

    function _createPopup(notifData) {
        var active = _activePopups();
        if (active.length >= maxVisiblePopups) {
            var unhovered = active.filter(function(p) {
                return !p.hovered;
            });
            var pool = unhovered.length > 0 ? unhovered : active;
            var oldest = pool.reduce(function(min, p) {
                return p.seq < min.seq ? p : min;
            }, pool[0]);
            if (oldest)
                oldest.startExit();

        }
        var popup = popupComponent.createObject(null, {
            "notifData": notifData,
            "seq": ++_seqCounter,
            "screenY": 0,
            "barWindowRef": barWindow
        });
        if (!popup) {
            MatusLogger.error("Notif", "Failed to create popup window");
            return ;
        }
        popupWindows.unshift(popup);
        _repositionAll();
        _scheduleSweeper();

        MatusLogger.log("Notif", "Created popup #" + _seqCounter + " for " + notifData.displayAppName);
    }

    function _startExit(notifData) {
        for (var i = 0; i < popupWindows.length; i++) {
            if (popupWindows[i] && popupWindows[i].notifData === notifData) {
                popupWindows[i].startExit();
                break;
            }
        }
    }

    function _onPopupExitFinished(popup) {
        var idx = popupWindows.indexOf(popup);
        if (idx !== -1) {
            popupWindows.splice(idx, 1);
            popupWindows = popupWindows.slice();
        }
        _scheduleDestroy(popup);
        _repositionAll();
        _scheduleSweeper();
    }

    function _activePopups() {
        var result = [];
        for (var i = 0; i < popupWindows.length; i++) {
            var p = popupWindows[i];
            if (p && !p.exiting && p.visible)
                result.push(p);

        }
        return result;
    }

    function _repositionAll() {
        var active = _activePopups();
        var pinnedSlots = [];
        for (var i = 0; i < active.length; i++) {
            if (active[i].hovered)
                pinnedSlots.push({
                "y": active[i].screenY,
                "end": active[i].screenY + active[i].popupHeight + Theming.spacingSm
            });

        }
        pinnedSlots.sort(function(a, b) {
            return a.y - b.y;
        });
        var currentY = 0;
        for (var j = 0; j < active.length; j++) {
            if (active[j].hovered)
                continue;

            for (var k = 0; k < pinnedSlots.length; k++) {
                if (currentY >= pinnedSlots[k].y - 1 && currentY < pinnedSlots[k].end)
                    currentY = pinnedSlots[k].end;

            }
            active[j].screenY = currentY;
            currentY += active[j].popupHeight + Theming.spacingSm;
        }
    }

    function _scheduleDestroy(p) {
        if (!p)
            return ;

        pendingDestroys.push(p);
        if (!destroyTimer.running)
            destroyTimer.start();

    }

    function _processDestroyQueue() {
        if (pendingDestroys.length === 0)
            return ;

        var p = pendingDestroys.shift();
        if (p && p.destroy) {
            try {
                p.destroy();
            } catch (e) {
            }
        }
        if (pendingDestroys.length > 0)
            destroyTimer.restart();

    }

    function _sweepOnce() {
        var toRemove = [];
        for (var i = 0; i < popupWindows.length; i++) {
            var p = popupWindows[i];
            if (!p || p.status === Component.Null || (!p.visible && !p.exiting)) {
                toRemove.push(p);
                if (p.forceExit)
                    p.forceExit();

            }
        }
        if (toRemove.length) {
            popupWindows = popupWindows.filter(function(p) {
                return toRemove.indexOf(p) === -1;
            });
            _repositionAll();
        }
        if (popupWindows.length === 0)
            sweeper.stop();

    }

    function _scheduleSweeper() {
        if (popupWindows.length > 0 && !sweeper.running)
            sweeper.start();

    }

    Component.onCompleted: {
        MatusLogger.log("Notif", "Notification popup manager ready");
    }

    Component {
        id: popupComponent

        NotificationPopup {
            onExitFinished: root._onPopupExitFinished(this)
            onDismissRequested: {
                if (notifData)
                    MatusNotificationService.dismissPopup(notifData);

            }
        }

    }

    Connections {
        function onPopupAdded(notifData) {
            root._createPopup(notifData);
        }

        function onPopupRemoved(notifData) {
            root._startExit(notifData);
        }

        target: MatusNotificationService
    }

    Timer {
        id: destroyTimer

        interval: 100
        onTriggered: root._processDestroyQueue()
    }

    Timer {
        id: sweeper

        interval: 2000
        repeat: true
        onTriggered: root._sweepOnce()
    }

}
