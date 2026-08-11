pragma Singleton

import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    // --- Public API ---
    property var dismissable: []

    // --- Grab & Focus State ---
    property bool _wanted: dismissable.length > 0
    property bool _held: false
    property bool _compositorCleared: false
    property var _restoreToplevel: null
    property int _restoreWorkspaceId: -1

    signal dismissed

    function register(panelWindow) {
        if (!panelWindow)
            return;

        MatusLogger.log("Grab", "register called for: " + panelWindow);
        if (dismissable.indexOf(panelWindow) < 0) {
            var arr = [];
            for (var i = 0; i < dismissable.length; i++) {
                arr.push(dismissable[i]);
            }
            arr.push(panelWindow);
            dismissable = arr;
            MatusLogger.log("Grab", "dismissable count now: " + dismissable.length);
        }
    }

    function unregister(panelWindow) {
        if (!panelWindow)
            return;

        MatusLogger.log("Grab", "unregister called for: " + panelWindow);
        var idx = dismissable.indexOf(panelWindow);
        if (idx >= 0) {
            var arr = [];
            for (var i = 0; i < dismissable.length; i++) {
                if (i !== idx)
                    arr.push(dismissable[i]);
            }
            dismissable = arr;
            MatusLogger.log("Grab", "dismissable count now: " + dismissable.length);
        }
    }

    function dismiss() {
        MatusLogger.log("Grab", "dismiss requested");
        dismissable = [];
        root.dismissed();
    }

    on_WantedChanged: {
        MatusLogger.log("Grab", "wanted changed: " + _wanted + ", currently held: " + _held);
        if (!_wanted) {
            if (_held) {
                MatusLogger.log("Grab", "starting release timer (50ms delay)");
                _releaseTimer.restart();
            }
        } else {
            _releaseTimer.stop();
            _held = true;
            _compositorCleared = false;
            _restoreToplevel = ToplevelManager.activeToplevel;
            _restoreWorkspaceId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
            MatusLogger.log("Grab", "grab active, snapshot toplevel: " + (_restoreToplevel ? _restoreToplevel.title : "null") + " on ws: " + _restoreWorkspaceId);
            grab.active = true;
        }
    }

    Timer {
        id: _releaseTimer

        interval: 50
        onTriggered: {
            root._held = false;
            grab.active = false;
            var currentWs = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
            var workspaceChanged = currentWs !== root._restoreWorkspaceId;
            MatusLogger.log("Grab", "release timer triggered. currentWs: " + currentWs + ", restoreWs: " + root._restoreWorkspaceId + ", changed: " + workspaceChanged + ", cleared: " + root._compositorCleared);
            if (root._compositorCleared || workspaceChanged) {
                MatusLogger.log("Grab", "skipping toplevel restore");
                root._restoreToplevel = null;
            } else {
                var toplevel = root._restoreToplevel;
                root._restoreToplevel = null;
                if (toplevel) {
                    MatusLogger.log("Grab", "restoring toplevel focus: " + toplevel.title);
                    Qt.callLater(function () {
                        toplevel.activate();
                    });
                } else {
                    MatusLogger.log("Grab", "no snapshot toplevel to restore");
                }
            }
        }
    }

    HyprlandFocusGrab {
        id: grab

        windows: root.dismissable
        onCleared: {
            MatusLogger.log("Grab", "grab cleared by compositor (outside click)");
            root._compositorCleared = true;
            root.dismiss();
        }
    }
}
