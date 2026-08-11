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

        if (dismissable.indexOf(panelWindow) < 0) {
            var arr = [];
            for (var i = 0; i < dismissable.length; i++) {
                arr.push(dismissable[i]);
            }
            arr.push(panelWindow);
            dismissable = arr;
        }
    }

    function unregister(panelWindow) {
        if (!panelWindow)
            return;

        var idx = dismissable.indexOf(panelWindow);
        if (idx >= 0) {
            var arr = [];
            for (var i = 0; i < dismissable.length; i++) {
                if (i !== idx)
                    arr.push(dismissable[i]);
            }
            dismissable = arr;
        }
    }

    function dismiss() {
        dismissable = [];
        root.dismissed();
    }

    on_WantedChanged: {
        if (!_wanted) {
            if (_held)
                _releaseTimer.restart();
        } else {
            _releaseTimer.stop();
            var wasHeld = _held;
            _held = true;
            _compositorCleared = false;
            _restoreToplevel = ToplevelManager.activeToplevel;
            _restoreWorkspaceId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;

            if (wasHeld) {
                grab.active = false;
                Qt.callLater(function () {
                    if (root._wanted)
                        grab.active = true;
                });
            } else {
                grab.active = true;
            }
        }
    }

    Timer {
        id: _releaseTimer

        interval: 50
        onTriggered: {
            root._held = false;
            grab.active = false;
            var workspaceChanged = (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1) !== root._restoreWorkspaceId;
            if (root._compositorCleared || workspaceChanged) {
                root._restoreToplevel = null;
            } else {
                var toplevel = root._restoreToplevel;
                root._restoreToplevel = null;
                if (toplevel) {
                    Qt.callLater(function () {
                        toplevel.activate();
                    });
                }
            }
        }
    }

    HyprlandFocusGrab {
        id: grab

        windows: root.dismissable
        onCleared: {
            root._compositorCleared = true;
            root.dismiss();
        }
    }
}
