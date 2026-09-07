pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Core

// Per-screen snip overlay: a grim capture of the monitor runs BEFORE this
// window maps (two-phase open) so the dim layer never bakes into the shot.
// The ppm is then shown as a frozen picker surface with three modes:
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

    // Cached Hyprland toplevels for this monitor, sorted by z-order (tiled first, floating last)
    property var cachedWindows: []

    property bool preparationDone: false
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
        if (root.dragging)
            return "crop";
        if (root.fullscreenMode)
            return "fullscreen";
        if (root.windowMode)
            return "content_cut";
        return "crop_free";
    }

    // --- Signals ---
    signal snipped(var screenItem, string monitorName, int cropX, int cropY, int cropWidth, int cropHeight)
    signal cancelled

    // --- Functions ---
    function refreshWindowCache() {
        if (!root.monitor) {
            root.cachedWindows = [];
            return;
        }
        const list = [];
        const toplevels = Hyprland.toplevels;
        if (!toplevels) {
            root.cachedWindows = [];
            return;
        }
        const all = (typeof toplevels.values === "function") ? Array.from(toplevels.values()) : (toplevels.values || toplevels);
        for (let i = 0; i < all.length; i++) {
            const w = all[i];
            if (w && w.monitor && w.monitor.name === root.monitor.name)
                list.push(w);
        }
        list.sort(function (a, b) {
            const aFloating = (a.lastIpcObject && a.lastIpcObject.floating) ? 1 : 0;
            const bFloating = (b.lastIpcObject && b.lastIpcObject.floating) ? 1 : 0;
            if (aFloating !== bFloating)
                return aFloating - bFloating;
            const aFocus = (a.lastIpcObject && a.lastIpcObject.focusHistoryID !== undefined) ? a.lastIpcObject.focusHistoryID : 999;
            const bFocus = (b.lastIpcObject && b.lastIpcObject.focusHistoryID !== undefined) ? b.lastIpcObject.focusHistoryID : 999;
            return bFocus - aFocus;
        });
        root.cachedWindows = list;
    }

    function hitWindow(localX, localY) {
        if (!root.monitor || !root.monitor.lastIpcObject)
            return null;
        const mx0 = root.monitor.lastIpcObject.x;
        const my0 = root.monitor.lastIpcObject.y;

        const list = root.cachedWindows;
        for (let i = list.length - 1; i >= 0; i--) {
            const w = list[i];
            if (!w || !w.lastIpcObject)
                continue;
            if (w.lastIpcObject.mapped === false || w.lastIpcObject.hidden === true)
                continue;
            const winWsId = w.workspace ? w.workspace.id : (w.lastIpcObject.workspace ? w.lastIpcObject.workspace.id : -1);
            const activeWsId = root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : -1;
            const spWsId = (root.monitor && root.monitor.lastIpcObject && root.monitor.lastIpcObject.specialWorkspace) ? root.monitor.lastIpcObject.specialWorkspace.id : 0;
            if (winWsId !== activeWsId && (spWsId === 0 || winWsId !== spWsId) && !w.lastIpcObject.pinned)
                continue;
            const wx = w.lastIpcObject.at[0] - mx0;
            const wy = w.lastIpcObject.at[1] - my0;
            const ww = w.lastIpcObject.size[0];
            const wh = w.lastIpcObject.size[1];
            if (localX >= wx && localX <= wx + ww && localY >= wy && localY <= wy + wh) {
                return {
                    x: wx,
                    y: wy,
                    w: ww,
                    h: wh,
                    clientClass: w.lastIpcObject.class || "",
                    title: w.lastIpcObject.title || w.title || "",
                    at: w.lastIpcObject.at,
                    size: w.lastIpcObject.size
                };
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
    visible: root.host !== null && root.host.snipOpen && root.preparationDone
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
            freezeFrame.forceActiveFocus();
            root.syncModeGeometry();
        }
    }

    Behavior on selX {
        enabled: !root.dragging && root.windowMode

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on selY {
        enabled: !root.dragging && root.windowMode

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on selWidth {
        enabled: !root.dragging && root.windowMode

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on selHeight {
        enabled: !root.dragging && root.windowMode

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Connections {
        function onCurrentModeChanged() {
            if (root.visible)
                root.syncModeGeometry();
        }

        function onSnipOpenChanged() {
            if (root.host && !root.host.snipOpen) {
                root.preparationDone = false;
                root.dragging = false;
                root.hoveredWindow = null;
                root.cachedWindows = [];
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

    // Freeze-frame capture: spawns when the host opens a session; the window
    // only maps once the ppm is fully on disk (onExited).
    Process {
        running: root.host !== null && root.host.snipOpen
        command: ["bash", "-c", "mkdir -p '" + root.host.snipDir + "' && exec grim -o '" + root.monitorName + "' -t ppm '" + root.capturePath + "'"]
        onExited: function (code) {
            if (code !== 0) {
                MatusLogger.error("Snip", "grim capture failed on " + root.monitorName);
                return;
            }
            if (root.host && root.host.snipOpen)
                root.preparationDone = true;
        }
    }

    // Fade wrapper — PanelWindow is a Window and has no opacity, so the
    // cancel fade (host.closing) targets this content Item instead.
    Item {
        id: fadeRoot

        anchors.fill: parent
        opacity: root.host !== null && root.host.closing ? 0 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }

        // Frozen frame — sync-decoded ppm (raw format, near-memcpy decode).
        Image {
            id: freezeFrame

            anchors.fill: parent
            source: root.preparationDone ? "file://" + root.capturePath : ""
            asynchronous: false
            cache: false
            focus: true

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
        }

        // Dim, selection cutout, border, dimension badge, window class label.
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
        // Input is dead while the host is fading the overlay out.
        MouseArea {
            id: inputArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.host === null || !root.host.closing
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
            visible: inputArea.containsMouse && !root.fullscreenMode && (root.host === null || !root.host.closing)
            opacity: 0.3
            x: inputArea.mouseX
            width: 1
            color: Theming.primary
            anchors.top: parent.top
            anchors.bottom: parent.bottom
        }

        // Horizontal crosshair aim line
        Rectangle {
            z: 9998
            visible: inputArea.containsMouse && !root.fullscreenMode && (root.host === null || !root.host.closing)
            opacity: 0.3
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
            x: root.dragging ? (root.selX + root.selWidth) : inputArea.mouseX
            y: root.dragging ? (root.selY + root.selHeight) : inputArea.mouseY
            iconName: root.cursorIcon
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
        }
    }

    // Mode picker — its own per-screen Overlay window (namespace falls under
    // the shell blur catch-all; the snip surface itself stays no-blur). Sits
    // above the input area so tab clicks don't start drags.
    ModePicker {
        screen: root.screen
        shown: root.visible && !(root.host !== null && root.host.closing)
        currentMode: root.host ? root.host.currentMode : 0
        onModeSelected: mode => {
            if (root.host)
                root.host.currentMode = mode;
        }
    }
}
