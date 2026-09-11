pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations

// Reusable per-screen area picker overlay window.
// Supports both freeze-frame snapshot capture (for ScreenSnip) and live transparent
// overlay selection (for ScreenRecorder).
// Three selection modes:
//   Region (0)     — cross-cursor drag selects an undimmed rectangle
//   Window (1)     — hover snaps to the Hyprland client under cursor
//   Fullscreen (2) — whole monitor, click confirms
PanelWindow {
    id: root

    // --- Public API ---
    property var host: null
    property bool freezeFrame: false
    property string windowNamespace: "matushell:snip"
    property string pickerNamespace: "matushell:snippicker"

    // --- Local State ---
    readonly property var monitor: Hyprland.monitorFor(root.screen)
    readonly property string monitorName: root.monitor ? root.monitor.name : ""
    readonly property real monitorScale: root.monitor ? root.monitor.scale : 1
    readonly property string capturePath: (root.host && root.host.snipDir ? root.host.snipDir : "/tmp") + "/" + root.monitorName + ".ppm"
    readonly property bool windowMode: root.host !== null && root.host.currentMode === 1
    readonly property bool fullscreenMode: root.host !== null && root.host.currentMode === 2

    // Preparation gating:
    // If freezeFrame is true, wait for screencopy and grim ppm capture.
    // If freezeFrame is false, preparation is immediately ready on open.
    readonly property bool screencopyReady: !root.freezeFrame || (root.host !== null && root.host.isOpen && freezeFrameItem.hasContent)
    property bool cropCaptureDone: !root.freezeFrame
    readonly property bool preparationDone: root.screencopyReady && root.cropCaptureDone

    // Cached Hyprland toplevels for this monitor, sorted by z-order
    property var cachedWindows: []
    property var hoveredWindow: null
    property bool dragging: false
    property real pressX: 0
    property real pressY: 0

    // Selection rect in local logical coordinates
    property real selX: 0
    property real selY: 0
    property real selWidth: 0
    property real selHeight: 0

    // Cursor icon follows the task, not the selection mode:
    // snipper (freeze-frame) = cutout scissors, recorder = camera
    readonly property string cursorIcon: root.freezeFrame ? "content_cut" : "videocam"

    // --- Signals ---
    signal confirmed(var screenItem, string monitorName, int cropX, int cropY, int cropWidth, int cropHeight, int globalX, int globalY, var win)
    signal cancelled

    // --- Functions ---
    function refreshWindowCache() {
        if (!root.monitor || !root.monitor.lastIpcObject) {
            root.cachedWindows = [];
            return;
        }
        const mx0 = root.monitor.lastIpcObject.x;
        const my0 = root.monitor.lastIpcObject.y;
        const activeWsId = root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : -1;
        const spWsId = (root.monitor && root.monitor.lastIpcObject && root.monitor.lastIpcObject.specialWorkspace) ? root.monitor.lastIpcObject.specialWorkspace.id : 0;

        const toplevels = Hyprland.toplevels;
        if (!toplevels) {
            root.cachedWindows = [];
            return;
        }
        const all = (typeof toplevels.values === "function") ? Array.from(toplevels.values()) : (toplevels.values || toplevels);
        const list = [];
        for (let i = 0; i < all.length; i++) {
            const w = all[i];
            if (!w || !w.lastIpcObject)
                continue;
            const obj = w.lastIpcObject;
            if (obj.mapped === false || obj.hidden === true)
                continue;
            if (!obj.at || !obj.size)
                continue;
            if (!w.monitor || w.monitor.name !== root.monitor.name)
                continue;
            const winWsId = w.workspace ? w.workspace.id : (obj.workspace ? obj.workspace.id : -1);
            if (winWsId !== activeWsId && (spWsId === 0 || winWsId !== spWsId) && !obj.pinned)
                continue;

            const wx = obj.at[0] - mx0;
            const wy = obj.at[1] - my0;
            const ww = obj.size[0];
            const wh = obj.size[1];

            list.push({
                x: wx,
                y: wy,
                w: ww,
                h: wh,
                floating: obj.floating ? 1 : 0,
                focusId: obj.focusHistoryID !== undefined ? obj.focusHistoryID : 999,
                clientClass: obj.class || "",
                title: obj.title || w.title || "",
                at: obj.at,
                size: obj.size
            });
        }

        list.sort(function (a, b) {
            if (a.floating !== b.floating)
                return b.floating - a.floating;
            return a.focusId - b.focusId;
        });
        root.cachedWindows = list;
    }

    function hitWindow(lx, ly) {
        for (let i = 0; i < root.cachedWindows.length; i++) {
            const w = root.cachedWindows[i];
            if (lx >= w.x && lx < w.x + w.w && ly >= w.y && ly < w.y + w.h)
                return w;
        }
        return null;
    }

    function updateHoveredWindow(lx, ly) {
        if (!root.windowMode || root.dragging)
            return;
        const hit = root.hitWindow(lx, ly);
        if (!hit) {
            root.hoveredWindow = null;
            root.selX = 0;
            root.selY = 0;
            root.selWidth = 0;
            root.selHeight = 0;
            return;
        }

        const isSameWindow = root.hoveredWindow && root.hoveredWindow.at[0] === hit.at[0] && root.hoveredWindow.at[1] === hit.at[1] && root.hoveredWindow.size[0] === hit.size[0] && root.hoveredWindow.size[1] === hit.size[1];
        if (isSameWindow)
            return;

        root.hoveredWindow = hit;
        root.selX = hit.x;
        root.selY = hit.y;
        root.selWidth = hit.w;
        root.selHeight = hit.h;
    }

    function syncModeGeometry() {
        if (root.fullscreenMode) {
            root.hoveredWindow = null;
            root.cachedWindows = [];
            root.selX = 0;
            root.selY = 0;
            root.selWidth = root.width;
            root.selHeight = root.height;
        } else if (root.windowMode) {
            root.refreshWindowCache();
            cursorPosProcess.running = true;
            Hyprland.refreshToplevels();
            toplevelsRefreshTimer.restart();
        } else {
            root.hoveredWindow = null;
            root.cachedWindows = [];
            root.selX = 0;
            root.selY = 0;
            root.selWidth = 0;
            root.selHeight = 0;
        }
    }

    function confirmWindowSelection(win) {
        if (!win || !root.monitor || !root.monitor.lastIpcObject)
            return;
        const scale = root.monitorScale;
        const mx0 = root.monitor.lastIpcObject.x;
        const my0 = root.monitor.lastIpcObject.y;
        let cropX = Math.round((win.at[0] - mx0) * scale);
        let cropY = Math.round((win.at[1] - my0) * scale);
        let cropWidth = Math.round(win.size[0] * scale);
        let cropHeight = Math.round(win.size[1] * scale);

        const maxW = Math.round(root.width * scale);
        const maxH = Math.round(root.height * scale);
        if (cropX < 0) {
            cropWidth += cropX;
            cropX = 0;
        }
        if (cropY < 0) {
            cropHeight += cropY;
            cropY = 0;
        }
        cropWidth = Math.min(cropWidth, maxW - cropX);
        cropHeight = Math.min(cropHeight, maxH - cropY);

        if (cropWidth > 0 && cropHeight > 0)
            root.confirmed(root.screen, root.monitorName, cropX, cropY, cropWidth, cropHeight, win.at[0], win.at[1], win);
    }

    function confirmFullscreenSelection() {
        const mx0 = (root.monitor && root.monitor.lastIpcObject) ? root.monitor.lastIpcObject.x : 0;
        const my0 = (root.monitor && root.monitor.lastIpcObject) ? root.monitor.lastIpcObject.y : 0;
        const fullW = Math.round(root.width * root.monitorScale);
        const fullH = Math.round(root.height * root.monitorScale);
        root.confirmed(root.screen, root.monitorName, 0, 0, fullW, fullH, mx0, my0, null);
    }

    // --- Window Settings ---
    visible: root.host !== null && root.host.isOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: root.windowNamespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !(root.host !== null && root.host.closing) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: root.host !== null && root.host.closing ? emptyRegion : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onVisibleChanged: {
        if (root.visible) {
            fadeRoot.forceActiveFocus();
            root.syncModeGeometry();
        }
    }

    // Window-mode snap animation
    Behavior on selX {
        enabled: !root.dragging && root.windowMode

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on selY {
        enabled: !root.dragging && root.windowMode

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on selWidth {
        enabled: !root.dragging && root.windowMode

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on selHeight {
        enabled: !root.dragging && root.windowMode

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Connections {
        function onCurrentModeChanged() {
            if (root.visible)
                root.syncModeGeometry();
        }

        function onIsOpenChanged() {
            if (root.host && !root.host.isOpen) {
                root.cropCaptureDone = !root.freezeFrame;
                root.hoveredWindow = null;
                root.cachedWindows = [];
                root.dragging = false;
                root.pressX = 0;
                root.pressY = 0;
                root.selX = 0;
                root.selY = 0;
                root.selWidth = 0;
                root.selHeight = 0;
            }
        }

        target: root.host
    }

    Region {
        id: emptyRegion
    }

    // Initial cursor sync on open
    Process {
        id: cursorPosProcess

        command: ["hyprctl", "cursorpos", "-j"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const pos = JSON.parse(this.text.trim());
                    if (root.monitor && root.monitor.lastIpcObject) {
                        const localX = pos.x - root.monitor.lastIpcObject.x;
                        const localY = pos.y - root.monitor.lastIpcObject.y;
                        if (localX >= 0 && localX <= root.width && localY >= 0 && localY <= root.height)
                            root.updateHoveredWindow(localX, localY);
                    }
                } catch (e) {}
            }
        }
    }

    // Crop source for freeze-frame capture chain (grim ppm)
    Process {
        running: root.freezeFrame && root.host !== null && root.host.isOpen
        command: ["bash", "-c", "mkdir -p '" + (root.host && root.host.snipDir ? root.host.snipDir : "/tmp") + "' && exec grim -o '" + root.monitorName + "' -t ppm '" + root.capturePath + "'"]
        onExited: function (code) {
            if (code !== 0) {
                MatusLogger.error("Snip", "grim capture failed on " + root.monitorName);
                root.cancelled();
                return;
            }
            if (root.host && root.host.isOpen)
                root.cropCaptureDone = true;
        }
    }

    Timer {
        id: toplevelsRefreshTimer

        interval: 60
        onTriggered: {
            root.refreshWindowCache();
            root.updateHoveredWindow(inputArea.mouseX, inputArea.mouseY);
        }
    }

    Connections {
        function onRawEvent(event) {
            if (!root.visible || !root.windowMode)
                return;
            if (event.name === "openwindow" || event.name === "closewindow" || event.name === "movewindowv2" || event.name === "fullscreen" || event.name === "activewindowv2") {
                Hyprland.refreshToplevels();
                toplevelsRefreshTimer.restart();
            }
        }

        target: Hyprland
    }

    // Fade wrapper for cancel fade
    Item {
        id: fadeRoot

        anchors.fill: parent
        focus: true
        opacity: root.host !== null && root.host.closing ? 0 : 1

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Escape) {
                root.cancelled();
                event.accepted = true;
                return;
            }
            if (root.dragging || !root.host || root.host.closing)
                return;
            if (event.key === Qt.Key_R)
                root.host.currentMode = 0;
            else if (event.key === Qt.Key_W)
                root.host.currentMode = 1;
            else if (event.key === Qt.Key_F)
                root.host.currentMode = 2;
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Frozen frame ScreencopyView (used only when freezeFrame is true)
        ScreencopyView {
            id: freezeFrameItem

            anchors.fill: parent
            captureSource: (root.freezeFrame && root.host !== null && root.host.isOpen) ? root.screen : null
            live: false
        }

        // Selection cutout, border, dimension badge, window class label.
        // Dim holds from open (not gated on preparationDone) so tool switches
        // don't flash the screen undimmed during the capture gap
        AreaSelection {
            dimActive: root.visible
            borderVisible: root.fullscreenMode || (root.windowMode && root.hoveredWindow !== null) || (root.dragging && root.selWidth > 0 && root.selHeight > 0)
            selX: root.selX
            selY: root.selY
            selWidth: root.selWidth
            selHeight: root.selHeight
            highlightLabel: root.windowMode && root.hoveredWindow ? (root.hoveredWindow.clientClass || root.hoveredWindow.title) : ""
        }

        // Selection input
        MouseArea {
            id: inputArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.host === null || (!root.host.closing && root.preparationDone)
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: function (mouse) {
                if (mouse.button === Qt.RightButton) {
                    root.cancelled();
                    return;
                }
                if (root.windowMode) {
                    root.updateHoveredWindow(mouse.x, mouse.y);
                } else {
                    root.dragging = true;
                    root.pressX = mouse.x;
                    root.pressY = mouse.y;
                    root.selX = mouse.x;
                    root.selY = mouse.y;
                    root.selWidth = 0;
                    root.selHeight = 0;
                }
            }
            onPositionChanged: function (mouse) {
                if (root.windowMode) {
                    root.updateHoveredWindow(mouse.x, mouse.y);
                } else if (root.dragging) {
                    root.selX = Math.min(root.pressX, mouse.x);
                    root.selY = Math.min(root.pressY, mouse.y);
                    root.selWidth = Math.abs(mouse.x - root.pressX);
                    root.selHeight = Math.abs(mouse.y - root.pressY);
                }
            }
            onReleased: function (mouse) {
                if (root.windowMode) {
                    if (root.hoveredWindow)
                        root.confirmWindowSelection(root.hoveredWindow);
                    return;
                }
                if (root.fullscreenMode) {
                    root.confirmFullscreenSelection();
                    return;
                }
                if (!root.dragging)
                    return;
                root.dragging = false;
                const scale = root.monitorScale;
                const maxW = Math.round(root.width * scale);
                const maxH = Math.round(root.height * scale);
                let cropX = Math.max(0, Math.round(root.selX * scale));
                let cropY = Math.max(0, Math.round(root.selY * scale));
                let cropWidth = Math.min(Math.round(root.selWidth * scale), maxW - cropX);
                let cropHeight = Math.min(Math.round(root.selHeight * scale), maxH - cropY);

                if (cropWidth < 16 || cropHeight < 16)
                    return;

                const mx0 = (root.monitor && root.monitor.lastIpcObject) ? root.monitor.lastIpcObject.x : 0;
                const my0 = (root.monitor && root.monitor.lastIpcObject) ? root.monitor.lastIpcObject.y : 0;
                const globalX = Math.round(mx0 + root.selX);
                const globalY = Math.round(my0 + root.selY);

                root.confirmed(root.screen, root.monitorName, cropX, cropY, cropWidth, cropHeight, globalX, globalY, null);
            }
        }

        // Vertical crosshair aim line
        Rectangle {
            z: 9998
            visible: inputArea.containsMouse && !root.windowMode && !root.fullscreenMode && (root.host === null || !root.host.closing)
            opacity: 0.25
            x: inputArea.mouseX
            width: 1
            color: Theming.primary
            anchors.top: parent.top
            anchors.bottom: parent.bottom
        }

        // Horizontal crosshair aim line
        Rectangle {
            z: 9998
            visible: inputArea.containsMouse && !root.windowMode && !root.fullscreenMode && (root.host === null || !root.host.closing)
            opacity: 0.25
            y: inputArea.mouseY
            height: 1
            color: Theming.primary
            anchors.left: parent.left
            anchors.right: parent.right
        }

        // Dynamic Mode Cursor Indicator
        AreaCursorGuide {
            id: cursorGuide

            z: 9999
            x: Math.min(root.width - cursorGuide.width - 2, root.dragging ? (root.selX + root.selWidth + 2) : (inputArea.mouseX + 4))
            y: Math.min(root.height - cursorGuide.height - 2, root.dragging ? (root.selY + root.selHeight + 2) : (inputArea.mouseY + 4))
            iconName: root.cursorIcon
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
        }
    }

    // Tool-switch handoff: the picker closes the open host instantly, then the
    // deferred emission is the only opener, so the other tool's capture starts
    // on a clean screen after our overlays unmap (50ms unmap guess; bump if a
    // capture ever bakes in the closing picker's dim)
    Timer {
        id: handoffTimer

        property bool toRecord: false
        property int mode: 0

        interval: 50
        onTriggered: {
            if (toRecord)
                MatusOverlays.recordRequested(mode);
            else
                MatusOverlays.snipRequested(mode);
        }
    }

    // Bottom Mode Picker
    AreaModePicker {
        id: modePicker

        screen: root.screen
        windowNamespace: root.pickerNamespace
        shown: root.visible && root.preparationDone && !(root.host !== null && root.host.closing)
        currentMode: root.host ? root.host.currentMode : 0
        recording: !root.freezeFrame
        onModeSelected: function (mode) {
            if (root.host)
                root.host.currentMode = mode;
        }
        onSwitchRequested: function (toRecord, mode) {
            if (root.host === null)
                return;
            root.host.closeInstant();
            modePicker.closeInstant();
            handoffTimer.toRecord = toRecord;
            handoffTimer.mode = mode;
            handoffTimer.restart();
        }
    }
}
