pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.Core

FloatingWindow {
    id: root

    default property alias contentData: contentItem.data

    // --- Public API ---
    property color surfaceColor: Theming.surface
    property real cornerRadius: Theming.radiusLg
    property bool enableShadow: true
    readonly property bool isOpen: visible && !closeTimer.running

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

        // Anchor active regular workspace before unmap to prevent Hyprland from falling back to MRU (gotcha #12).
        const ws = Hyprland.focusedWorkspace;
        if (ws && ws.id > 0 && !ws.name.startsWith("special:"))
            ws.activate();

        closeTimer.restart();
    }

    function toggle() {
        isOpen ? close() : open();
    }

    // --- Bindings ---
    color: "transparent"
    surfaceFormat.opaque: false

    onCloseRequested: close()
    onClosed: {
        closeTimer.stop();
        visible = false;
        closeFinished();
    }

    // --- Child Objects ---
    // Delay unmap so the async Hyprland IPC (ws.activate) connects and commits before the Wayland surface unmaps.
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
        // this window needs a hoverable leaf to reset the pointer velocity tracker.
        MouseArea {
            anchors.fill: parent
            z: 0
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }
    }
}
