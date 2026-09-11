pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations

// Per-screen snip overlay. The frozen backdrop is a single-shot ScreencopyView
// frame delivered while the surface still draws nothing, and the crop file is
// a grim ppm taken in the same pre-content window — so neither the dim nor the
// pill can bake into the shot (two-phase open). The ppm is never decoded for
// display; it exists only as the capture-chain crop source. Three modes:
//   Region     — cross-cursor drag carves an undimmed rectangle
//   Window     — hover snaps to the Hyprland client under the cursor
//   Fullscreen — the whole monitor, any click confirms
PanelWindow {
    id: root

    // --- Public API ---
    property var host: null

    // --- Local State ---
    readonly property var monitor: Hyprland.monitorFor(root.screen)
    readonly property string monitorName: root.monitor ? root.monitor.name : ""
    readonly property real monitorScale: root.monitor ? root.monitor.scale : 1
    readonly property string capturePath: (root.host ? root.host.snipDir : "/tmp") + "/" + root.monitorName + ".ppm"
    readonly property bool windowMode: root.host !== null && root.host.currentMode === ScreenSnip.Mode.Window
    readonly property bool fullscreenMode: root.host !== null && root.host.currentMode === ScreenSnip.Mode.Fullscreen

    // Two-phase open: content appears only once BOTH the frozen frame
    // (screencopy) and the crop file (grim) are on disk/GPU.
    readonly property bool screencopyReady: root.host !== null && root.host.snipOpen && freezeFrame.hasContent
    property bool cropCaptureDone: false
    readonly property bool preparationDone: root.screencopyReady && root.cropCaptureDone

    // Cached Hyprland toplevels for this monitor, sorted by z-order (tiled first, floating last)
    property var cachedWindows: []

    property var hoveredWindow: null
    property bool dragging: false
    property real pressX: 0
    property real pressY: 0
    property real curX: 0
    property real curY: 0

    // Selection rect in local logical coordinates
    property real selX: 0
    property real selY: 0
    property real selWidth: 0
    property real selHeight: 0

    // Dynamic mode cursor icon
    readonly property string cursorIcon: {
        if (root.fullscreenMode)
            return "fullscreen";
        if (root.windowMode)
            return "content_cut";
        return "crop";
    }

    // --- Signals ---
    signal snipped(var screenItem, string monitorName, int cropX, int cropY, int cropWidth, int cropHeight)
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
            // Freshly-created toplevels carry an empty IPC map until the next
            // full refresh — no geometry to hit-test with.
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
                return a.floating - b.floating;
            return b.focusId - a.focusId;
        });
        root.cachedWindows = list;
    }

    function hitWindow(localX, localY) {
        const list = root.cachedWindows;
        for (let i = list.length - 1; i >= 0; i--) {
            const w = list[i];
            if (localX >= w.x && localX <= w.x + w.w && localY >= w.y && localY <= w.y + w.h) {
                return w;
            }
        }
        return null;
    }

    function updateHoveredWindow(localX, localY, immediate) {
        if (!root.windowMode || !root.monitor || !root.host) {
            root.hoveredWindow = null;
            return;
        }
        const hit = root.hitWindow(localX, localY);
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
            // at/size geometry only arrives via the refreshToplevels
            // round-trip — issue it here so mode switches mid-session get
            // fresh IPC data; the timer rebuilds once it lands.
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

    function snipWindowSelection(win) {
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
            root.snipped(root.screen, root.monitorName, cropX, cropY, cropWidth, cropHeight);
    }

    function snipFullscreenSelection() {
        root.snipped(root.screen, root.monitorName, 0, 0, Math.round(root.width * root.monitorScale), Math.round(root.height * root.monitorScale));
    }

    // --- Window ---
    // `screen` is bound by the per-screen delegate in ScreenSnip.qml.
    visible: root.host !== null && root.host.snipOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "matushell:snip"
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

    // Window-mode snap settles cleanly — effects family, no overshoot, and the
    // animated values only drive shader uniforms + the border, not rects.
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

        function onSnipOpenChanged() {
            if (root.host && !root.host.snipOpen) {
                root.cropCaptureDone = false;
                root.hoveredWindow = null;
                root.cachedWindows = [];
                root.dragging = false;
                root.pressX = 0;
                root.pressY = 0;
                root.curX = 0;
                root.curY = 0;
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
                            root.updateHoveredWindow(localX, localY, true);
                    }
                } catch (e) {}
            }
        }
    }

    // Crop source for the capture chain: pre-content ppm, never decoded for
    // display. Gates input alongside the screencopy frame so a commit can
    // never race a half-written file.
    Process {
        running: root.host !== null && root.host.snipOpen
        command: ["bash", "-c", "mkdir -p '" + root.host.snipDir + "' && exec grim -o '" + root.monitorName + "' -t ppm '" + root.capturePath + "'"]
        onExited: function (code) {
            if (code !== 0) {
                MatusLogger.error("Snip", "grim capture failed on " + root.monitorName);
                return;
            }
            if (root.host && root.host.snipOpen)
                root.cropCaptureDone = true;
        }
    }

    // Delayed cache/hover rebuild after refreshToplevels round-trips.
    Timer {
        id: toplevelsRefreshTimer

        interval: 60
        onTriggered: {
            root.refreshWindowCache();
            root.updateHoveredWindow(inputArea.mouseX, inputArea.mouseY);
        }
    }

    // Keep window-mode geometry fresh while the session is open: Hyprland has
    // no cursor event, but window open/close/move events do reach the socket.
    Connections {
        function onRawEvent(event) {
            if (!root.visible || !root.windowMode)
                return;
            if (event.name === "openwindow" || event.name === "closewindow" || event.name === "movewindowv2" || event.name === "resizewindow" || event.name === "fullscreen" || event.name === "activewindowv2") {
                Hyprland.refreshToplevels();
                toplevelsRefreshTimer.restart();
            }
        }

        target: Hyprland
    }

    // Fade wrapper — PanelWindow is a Window and has no opacity, so the
    // cancel fade (host.closing) targets this content Item instead.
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
                root.host.currentMode = ScreenSnip.Mode.Region;
            else if (event.key === Qt.Key_W)
                root.host.currentMode = ScreenSnip.Mode.Window;
            else if (event.key === Qt.Key_F)
                root.host.currentMode = ScreenSnip.Mode.Fullscreen;
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Frozen frame — single-shot screencopy, connected only while a snip
        // session is open (otherwise it would grab and keep a boot-time frame).
        // The view draws nothing until the first frame arrives, and live:false
        // stops after it, so showing content afterwards can never bake into
        // the capture.
        ScreencopyView {
            id: freezeFrame

            anchors.fill: parent
            captureSource: root.host !== null && root.host.snipOpen ? root.screen : null
            live: false
        }

        // Dim shader, selection cutout, border, dimension badge, window class label.
        SnipSelection {
            dimActive: root.preparationDone
            borderVisible: root.fullscreenMode || (root.windowMode && root.hoveredWindow !== null) || (root.dragging && root.selWidth > 0 && root.selHeight > 0)
            selX: root.selX
            selY: root.selY
            selWidth: root.selWidth
            selHeight: root.selHeight
            highlightLabel: root.windowMode && root.hoveredWindow ? (root.hoveredWindow.clientClass || root.hoveredWindow.title) : ""
        }

        // Selection input: left-drag carves a region, right-click cancels,
        // plain clicks confirm the targeted window (window mode).
        // hoverEnabled doubles as the surface-wide hover sink (gotchas §14).
        // Input is dead until the capture is prepared and while the host fades out.
        MouseArea {
            id: inputArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.host === null || (!root.host.closing && root.preparationDone)
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.cancelled();
                    return;
                }
                if (root.windowMode) {
                    root.updateHoveredWindow(mouse.x, mouse.y, false);
                } else {
                    root.dragging = true;
                    root.pressX = mouse.x;
                    root.pressY = mouse.y;
                    root.curX = mouse.x;
                    root.curY = mouse.y;
                    root.selX = mouse.x;
                    root.selY = mouse.y;
                    root.selWidth = 0;
                    root.selHeight = 0;
                }
            }
            onPositionChanged: mouse => {
                if (root.windowMode) {
                    root.updateHoveredWindow(mouse.x, mouse.y, false);
                } else if (root.dragging) {
                    root.curX = mouse.x;
                    root.curY = mouse.y;
                    root.selX = Math.min(root.pressX, mouse.x);
                    root.selY = Math.min(root.pressY, mouse.y);
                    root.selWidth = Math.abs(mouse.x - root.pressX);
                    root.selHeight = Math.abs(mouse.y - root.pressY);
                }
            }
            onReleased: mouse => {
                if (root.windowMode) {
                    if (root.hoveredWindow)
                        root.snipWindowSelection(root.hoveredWindow);
                    return;
                }
                if (root.fullscreenMode) {
                    root.snipFullscreenSelection();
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
                // Tiny rect = a click, not a drag — ignore it.
                if (cropWidth < 16 || cropHeight < 16)
                    return;
                root.snipped(root.screen, root.monitorName, cropX, cropY, cropWidth, cropHeight);
            }
        }

        // Vertical crosshair aim line
        Rectangle {
            z: 9998
            visible: inputArea.containsMouse && !root.dragging && !root.fullscreenMode && (root.host === null || !root.host.closing)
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
            visible: inputArea.containsMouse && !root.dragging && !root.fullscreenMode && (root.host === null || !root.host.closing)
            opacity: 0.25
            y: inputArea.mouseY
            height: 1
            color: Theming.primary
            anchors.left: parent.left
            anchors.right: parent.right
        }

        // Dynamic Mode Cursor Indicator
        CursorGuide {
            id: cursorGuide

            z: 9999
            x: Math.min(root.width - cursorGuide.width - 2, root.dragging ? (root.selX + root.selWidth + 2) : (inputArea.mouseX + 4))
            y: Math.min(root.height - cursorGuide.height - 2, root.dragging ? (root.selY + root.selHeight + 2) : (inputArea.mouseY + 4))
            iconName: root.cursorIcon
            visible: inputArea.containsMouse && !root.fullscreenMode && (root.host === null || !root.host.closing)
        }
    }

    // Mode picker — its own per-screen Overlay window so the compositor can
    // blur it via the matushell:snippicker namespace (the snip surface itself
    // stays no-blur: it is an opaque frozen frame). preparationDone keeps the
    // pill from mapping over the live screen before the frame arrives.
    ModePicker {
        screen: root.screen
        shown: root.visible && root.preparationDone && !(root.host !== null && root.host.closing)
        currentMode: root.host ? root.host.currentMode : 0
        onModeSelected: mode => {
            if (root.host)
                root.host.currentMode = mode;
        }
    }
}
