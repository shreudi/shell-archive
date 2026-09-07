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

    readonly property bool selWindow: root.windowMode && !root.dragging ? root.hoveredWindow : null

    property bool preparationDone: false

    property var hoveredWindow: null
    // Live selection rect in local logical coordinates.

    property bool dragging: false

    property real pressX: 0

    property real pressY: 0

    property real curX: 0

    property real curY: 0

    // Window mode snaps the selection itself to the hovered client (the
    // cutout, border and label follow); region mode tracks the drag.
    readonly property real selX: root.fullscreenMode ? 0 : root.selWindow ? root.selWindow.at[0] - root.monitor.x : Math.min(root.pressX, root.curX)

    readonly property real selY: root.fullscreenMode ? 0 : root.selWindow ? root.selWindow.at[1] - root.monitor.y : Math.min(root.pressY, root.curY)

    readonly property real selWidth: root.fullscreenMode ? root.width : root.selWindow ? root.selWindow.size[0] : Math.abs(root.curX - root.pressX)

    readonly property real selHeight: root.fullscreenMode ? root.height : root.selWindow ? root.selWindow.size[1] : Math.abs(root.curY - root.pressY)

    // --- Signals ---
    signal snipped(var screenItem, string monitorName, int cropX, int cropY, int cropWidth, int cropHeight)
    signal cancelled

    // --- Functions ---
    function updateHoveredWindow(localX, localY) {
        if (!root.windowMode || !root.monitor || !root.host) {
            root.hoveredWindow = null;
            return;
        }
        const globalX = localX + root.monitor.x;
        const globalY = localY + root.monitor.y;
        const workspaceId = Hyprland.activeWorkspace ? Hyprland.activeWorkspace.id : -1;
        root.hoveredWindow = root.host.windowList.find(function (win) {
            return win.monitor === root.monitorName && win.workspace && win.workspace.id === workspaceId && globalX >= win.at[0] && globalX < win.at[0] + win.size[0] && globalY >= win.at[1] && globalY < win.at[1] + win.size[1];
        }) || null;
    }

    function snipWindowSelection(win) {
        const scale = root.monitorScale;
        root.snipped(root.screen, root.monitorName, Math.round((win.at[0] - root.monitor.x) * scale), Math.round((win.at[1] - root.monitor.y) * scale), Math.round(win.size[0] * scale), Math.round(win.size[1] * scale));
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
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onVisibleChanged: {
        if (root.visible)
            freezeFrame.forceActiveFocus();
    }

    Connections {
        function onSnipOpenChanged() {
            if (root.host && !root.host.snipOpen) {
                root.preparationDone = false;
                root.dragging = false;
                root.hoveredWindow = null;
                // Reset the drag origin too, or the previous session's
                // selection cutout reappears the moment the dim fades in.
                root.pressX = 0;
                root.pressY = 0;
                root.curX = 0;
                root.curY = 0;
            }
        }

        target: root.host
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
            borderVisible: root.dragging || root.fullscreenMode || root.selWindow !== null
            selX: root.selX
            selY: root.selY
            selWidth: root.selWidth
            selHeight: root.selHeight
            highlightLabel: root.selWindow ? root.selWindow.class : ""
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
                root.updateHoveredWindow(mouse.x, mouse.y);
                root.dragging = true;
                root.pressX = mouse.x;
                root.pressY = mouse.y;
                root.curX = mouse.x;
                root.curY = mouse.y;
            }
            onPositionChanged: mouse => {
                if (root.dragging) {
                    root.curX = mouse.x;
                    root.curY = mouse.y;
                } else if (root.windowMode) {
                    root.updateHoveredWindow(mouse.x, mouse.y);
                }
            }
            onReleased: mouse => {
                if (!root.dragging)
                    return;
                root.dragging = false;
                if (root.fullscreenMode) {
                    root.snipFullscreenSelection();
                    return;
                }
                // A click (vs a drag) confirms the targeted window, if any.
                const moved = Math.abs(mouse.x - root.pressX) + Math.abs(mouse.y - root.pressY);
                if (moved < 4) {
                    if (root.hoveredWindow)
                        root.snipWindowSelection(root.hoveredWindow);
                    return;
                }
                const cropWidth = Math.round(root.selWidth * root.monitorScale);
                const cropHeight = Math.round(root.selHeight * root.monitorScale);
                // Tiny rect = a click, not a drag — ignore it.
                if (cropWidth < 16 || cropHeight < 16)
                    return;
                root.snipped(root.screen, root.monitorName, Math.round(root.selX * root.monitorScale), Math.round(root.selY * root.monitorScale), cropWidth, cropHeight);
            }
        }

        // Custom Scissors Cursor Indicator
        Rectangle {
            id: cursorIndicator

            // Offset slightly so the sharp corner points at the center of the crosshair
            x: inputArea.mouseX + 8
            y: inputArea.mouseY + 8
            width: 32
            height: 32
            color: Theming.primary

            // Teardrop shape
            topLeftRadius: 4
            topRightRadius: 16
            bottomLeftRadius: 16
            bottomRightRadius: 16

            // Only show when hovering over the window
            visible: inputArea.containsMouse

            Text {
                anchors.centerIn: parent
                text: "content_cut"

                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.fontSizeNormal
                color: Theming.primaryOn
            }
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
