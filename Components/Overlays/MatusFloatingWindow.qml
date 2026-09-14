pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

FloatingWindow {
    id: root

    default property alias contentData: contentItem.data

    // --- Public API ---
    property color surfaceColor: Theming.surface
    property real cornerRadius: Theming.radiusLg
    property bool enableShadow: true
    readonly property bool isOpen: visible && !closeTimer.running

    // --- Focus Restore (gotcha #12) ---
    // FloatingWindow is a regular xdg toplevel with no layer-shell grab, so Hyprland's
    // focus restoration on close reopens a just-closed special workspace if the active
    // workspace is empty. Snapshot the workspace/toplevel on open and anchor the workspace
    // before unmap to bypass the MRU fallback.
    property var restoreWorkspace: null
    property var restoreToplevel: null
    property int restoreWorkspaceId: -1

    // --- Signals ---
    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        closeTimer.stop();
        visible = true;
    }

    function close() {
        if (!visible || closeTimer.running)
            return;

        restoreFocus();
        closeTimer.restart();
    }

    function toggle() {
        isOpen ? close() : open();
    }

    function restoreFocus() {
        const ws = restoreWorkspace;
        const topl = restoreToplevel;
        const snapWsId = restoreWorkspaceId;
        restoreWorkspace = null;
        restoreToplevel = null;
        restoreWorkspaceId = -1;

        const curWsId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
        const workspaceChanged = curWsId !== snapWsId;

        // Anchor workspace before the unmap commits so Hyprland doesn't fall back to MRU.
        if (!workspaceChanged && ws)
            ws.activate();

        if (!workspaceChanged && topl) {
            Qt.callLater(function () {
                // Toplevel is deleted on close — a stale snapshot ref TypeErrors on
                // activate(), so verify it's still in the live toplevel set first.
                if (ToplevelManager.toplevels.values.indexOf(topl) >= 0)
                    topl.activate();
            });
        }
    }

    // --- Bindings ---
    color: "transparent"
    surfaceFormat.opaque: false

    onCloseRequested: close()
    onClosed: {
        closeTimer.stop();
        restoreFocus();
        visible = false;
        closeFinished();
    }

    onVisibleChanged: {
        if (visible) {
            closeTimer.stop();
            restoreWorkspace = Hyprland.focusedWorkspace;
            restoreWorkspaceId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;

            // Only snapshot toplevel if on the same regular workspace (never special/foreign).
            const hyprTopl = Hyprland.activeToplevel;
            const toplWs = hyprTopl?.workspace;
            if (hyprTopl && toplWs && toplWs.id === restoreWorkspaceId && toplWs.id > 0 && !toplWs.name.startsWith("special:"))
                restoreToplevel = hyprTopl.wayland;
            else
                restoreToplevel = null;
        } else {
            // Safety fallback if visible was set directly to false without close()
            if (restoreWorkspace !== null || restoreToplevel !== null)
                restoreFocus();
        }
    }

    // --- Child Objects ---
    // Delay unmap so the async Hyprland IPC (ws.activate) connects and commits
    // before the Wayland surface unmaps.
    Timer {
        id: closeTimer

        interval: 50
        onTriggered: {
            root.visible = false;
            root.closeFinished();
        }
    }

    // Background separated from content so the MultiEffect shadow doesn't distort content.
    Rectangle {
        id: bgRect

        anchors.fill: parent
        color: root.surfaceColor
        opacity: MatusConfig.appearance.baseTransparency
        radius: root.cornerRadius
        // Layer exists only for the shadow — skip the FBO pass entirely when shadows are off.
        layer.enabled: root.enableShadow && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theming.modalShadowColor
            shadowOpacity: Theming.modalShadowOpacity
            shadowBlur: Theming.modalShadowBlur
            shadowVerticalOffset: Theming.modalShadowOffsetY
            shadowHorizontalOffset: Theming.modalShadowOffsetX
        }
    }

    Item {
        id: contentItem

        anchors.fill: parent

        // Hover sink — gotchas §14: Hub/Polkit page content (rows, thumbnails,
        // buttons) materializes under a stationary cursor; every hover pass in
        // this window must find a hoverable leaf. Declared first so consumer
        // content aliases in above it. Hover-only; never consumes clicks.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }
    }
}
