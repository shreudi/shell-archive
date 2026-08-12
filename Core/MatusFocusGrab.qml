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

        if (dismissable.indexOf(panelWindow) < 0) {
            dismissable = dismissable.concat([panelWindow]);
            MatusLogger.log("FG", "register: ns=" + (panelWindow.WlrLayershell ? panelWindow.WlrLayershell.namespace : "?") + " dismissable.len=" + dismissable.length + " focusedWs.id=" + (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1) + " focusedWs.name=" + (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.name : "?"));
        }
    }

    function unregister(panelWindow) {
        if (!panelWindow)
            return;

        var idx = dismissable.indexOf(panelWindow);
        if (idx >= 0) {
            dismissable = dismissable.slice(0, idx).concat(dismissable.slice(idx + 1));
            MatusLogger.log("FG", "unregister: ns=" + (panelWindow.WlrLayershell ? panelWindow.WlrLayershell.namespace : "?") + " dismissable.len=" + dismissable.length + " wanted=" + wanted);
        }
    }

    function dismiss() {
        MatusLogger.log("FG", "dismiss(): clearing dismissable (len=" + dismissable.length + ") compositorCleared=" + compositorCleared);
        dismissable = [];
        root.dismissed();
    }

    onWantedChanged: {
        var curWsId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
        var curWsName = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.name : "?";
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
                MatusLogger.log("FG", "onWantedChanged FALSE: held=true restoreWs.id=" + root.restoreWorkspaceId + " curWs.id=" + curWsId + " curWs.name=" + curWsName + " workspaceChanged=" + workspaceChanged + " compositorCleared=" + compositorCleared + " ws.null=" + (ws === null));
                if (!workspaceChanged && ws) {
                    MatusLogger.log("FG", "  -> dispatching ws.activate() for ws.id=" + ws.id + " ws.name=" + ws.name);
                    ws.activate();
                } else {
                    MatusLogger.log("FG", "  -> SKIPPED ws.activate (workspaceChanged or ws null)");
                }
                releaseTimer.restart();
            } else {
                MatusLogger.log("FG", "onWantedChanged FALSE: held=FALSE (no grab to release)");
            }
        } else {
            MatusLogger.log("FG", "onWantedChanged TRUE: snapshotting restoreWs.id=" + curWsId + " restoreWs.name=" + curWsName + " wasHeld=" + held + " activeToplevel.null=" + (ToplevelManager.activeToplevel === null));
            releaseTimer.stop();
            const wasHeld = held;
            held = true;
            compositorCleared = false;
            restoreToplevel = ToplevelManager.activeToplevel;
            restoreWorkspace = Hyprland.focusedWorkspace;
            restoreWorkspaceId = curWsId;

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
            var curWsName = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.name : "?";
            var workspaceChanged = curWsId !== root.restoreWorkspaceId;
            var toplevel = root.restoreToplevel;
            MatusLogger.log("FG", "releaseTimer FIRED: restoreWs.id=" + root.restoreWorkspaceId + " curWs.id=" + curWsId + " curWs.name=" + curWsName + " workspaceChanged=" + workspaceChanged + " compositorCleared=" + root.compositorCleared + " grab.active=" + grab.active);
            root.restoreWorkspace = null;
            root.restoreToplevel = null;
            root.held = false;
            // The workspace anchor was already dispatched in onWantedChanged so the IPC
            // lands before this grab destroy. Toplevel restore is skipped on
            // compositorCleared (click-outside dismiss) since dragging focus back to the
            // old window is wrong when the user clicked away.
            grab.active = false;
            MatusLogger.log("FG", "  -> grab.active set to false (grab destroy sent on wl_display)");
            if (!root.compositorCleared && !workspaceChanged && toplevel) {
                MatusLogger.log("FG", "  -> dispatching deferred toplevel.activate()");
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
            var curWsId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
            var curWsName = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.name : "?";
            MatusLogger.log("FG", "grab.onCleared by COMPOSITOR: curWs.id=" + curWsId + " curWs.name=" + curWsName + " (grab was cleared by Hyprland — refocus may have already happened)");
            root.compositorCleared = true;
            root.dismiss();
        }
    }
}
