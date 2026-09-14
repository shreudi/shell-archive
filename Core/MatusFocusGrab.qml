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
    property var restoreWorkspace: null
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
        var curWsId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
        if (!wanted) {
            if (held) {
                // Anchor the snapshotted workspace BEFORE starting the release timer. The
                // dispatch is Hyprland IPC on a separate, async-connecting socket
                // (Quickshell opens a fresh QLocalSocket per call with a non-blocking
                // connectToServer — the write happens in a later event-loop callback), so
                // it needs this head start to land at Hyprland before the grab destroy
                // commits in releaseTimer (~50ms) and the layer surface unmap (animation
                // end). Dispatching ws.activate() alongside grab.active = false in the same
                // callback loses the race: the Wayland flush reaches Hyprland first and the
                // grab-release refocus falls back to MRU, reopening a just-closed special
                // workspace (gotcha #12).
                const ws = root.restoreWorkspace;
                const workspaceChanged = curWsId !== root.restoreWorkspaceId;
                if (!workspaceChanged && ws)
                    ws.activate();

                releaseTimer.restart();
            }
        } else {
            releaseTimer.stop();
            const wasHeld = held;
            held = true;
            compositorCleared = false;
            restoreWorkspace = Hyprland.focusedWorkspace;
            restoreWorkspaceId = curWsId;

            // Only snapshot toplevel if on the same regular workspace (never special/foreign).
            const hyprTopl = Hyprland.activeToplevel;
            const toplWs = hyprTopl?.workspace;
            if (hyprTopl && toplWs && toplWs.id === curWsId && toplWs.id > 0 && !toplWs.name.startsWith("special:"))
                restoreToplevel = hyprTopl.wayland;
            else
                restoreToplevel = null;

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
            var curWsId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
            var workspaceChanged = curWsId !== root.restoreWorkspaceId;
            var toplevel = root.restoreToplevel;
            root.restoreWorkspace = null;
            root.restoreToplevel = null;
            root.held = false;
            // The workspace anchor was already dispatched in onWantedChanged so the IPC
            // lands before this grab destroy. Toplevel restore is skipped on
            // compositorCleared (click-outside dismiss) since dragging focus back to the
            // old window is wrong when the user clicked away.
            grab.active = false;
            if (!root.compositorCleared && !workspaceChanged && toplevel) {
                Qt.callLater(function () {
                    // Toplevel is deleted on close — verify it's still live before activating.
                    if (ToplevelManager.toplevels.values.indexOf(toplevel) >= 0)
                        toplevel.activate();
                });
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
