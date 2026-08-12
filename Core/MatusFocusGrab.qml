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
    property bool wanted: dismissable.length > 0
    property bool held: false
    property bool compositorCleared: false
    property var restoreToplevel: null
    property int restoreWorkspaceId: -1

    signal dismissed

    function register(panelWindow) {
        if (!panelWindow)
            return;

        if (dismissable.indexOf(panelWindow) < 0)
            dismissable = dismissable.concat([panelWindow]);
    }

    function unregister(panelWindow) {
        if (!panelWindow)
            return;

        var idx = dismissable.indexOf(panelWindow);
        if (idx >= 0)
            dismissable = dismissable.slice(0, idx).concat(dismissable.slice(idx + 1));
    }

    function dismiss() {
        dismissable = [];
        root.dismissed();
    }

    onWantedChanged: {
        if (!wanted) {
            if (held)
                releaseTimer.restart();
        } else {
            releaseTimer.stop();
            var wasHeld = held;
            held = true;
            compositorCleared = false;
            restoreToplevel = ToplevelManager.activeToplevel;
            restoreWorkspaceId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;

            if (wasHeld) {
                grab.active = false;
                Qt.callLater(function () {
                    if (root.wanted)
                        grab.active = true;
                });
            } else {
                grab.active = true;
            }
        }
    }

    Timer {
        id: releaseTimer

        interval: 50
        onTriggered: {
            root.held = false;
            grab.active = false;
            var workspaceChanged = (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1) !== root.restoreWorkspaceId;
            if (root.compositorCleared || workspaceChanged) {
                root.restoreToplevel = null;
            } else {
                var toplevel = root.restoreToplevel;
                root.restoreToplevel = null;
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
            root.compositorCleared = true;
            root.dismiss();
        }
    }
}
