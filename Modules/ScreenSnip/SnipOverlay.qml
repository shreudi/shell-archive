import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Core

// Per-screen snip overlay: a grim capture of the monitor runs BEFORE this
// window maps (two-phase open) so the dim layer never bakes into the shot.
// The ppm is then shown as a frozen picker surface; dragging a rectangle
// carves an undimmed region out of the screen-wide dim.
PanelWindow {
    id: root

    // --- Public API ---
    property var host: null

    // --- Local State ---
    readonly property var monitor: Hyprland.monitorFor(root.screen)

    readonly property string monitorName: root.monitor ? root.monitor.name : ""

    readonly property real monitorScale: root.monitor ? root.monitor.scale : 1

    readonly property string capturePath: (root.host ? root.host.snipDir : "/tmp") + "/" + root.monitorName + ".ppm"

    property bool preparationDone: false
    // Live selection rect in local logical coordinates.

    property bool dragging: false

    property real pressX: 0

    property real pressY: 0

    property real curX: 0

    property real curY: 0

    readonly property real selX: Math.min(root.pressX, root.curX)

    readonly property real selY: Math.min(root.pressY, root.curY)

    readonly property real selWidth: Math.abs(root.curX - root.pressX)

    readonly property real selHeight: Math.abs(root.curY - root.pressY)

    // --- Signals ---
    signal snipped(var screenItem, string monitorName, int cropX, int cropY, int cropWidth, int cropHeight)
    signal cancelled

    // --- Window ---
    screen: modelData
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
            }
        }
    }

    // Dim-everything-except-selection: a transparent rect whose oversized
    // border floods the screen around the selection carve-out. Zero-size
    // selection (not dragging) = full dim.
    Rectangle {
        x: root.selX - border.width
        y: root.selY - border.width
        width: root.selWidth + border.width * 2
        height: root.selHeight + border.width * 2
        border.width: Math.ceil(Math.max(root.width, root.height)) * 2
        border.color: Theming.withAlpha(Theming.scrim, Theming.opacityScrim)
        opacity: root.preparationDone ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // Dashed selection border — white regardless of theme: it must contrast
    // with arbitrary screen content, not the shell palette (pedro pattern).
    Shape {
        x: root.selX
        y: root.selY
        width: root.selWidth
        height: root.selHeight
        visible: root.dragging && root.selWidth > 0 && root.selHeight > 0

        ShapePath {
            strokeWidth: 1
            strokeColor: Qt.rgba(1, 1, 1, 0.9)
            strokeStyle: ShapePath.DashLine
            dashPattern: [8, 4]
            startX: 0
            startY: 0

            PathLine {
                x: root.selWidth
                y: 0
            }

            PathLine {
                x: root.selWidth
                y: root.selHeight
            }

            PathLine {
                x: 0
                y: root.selHeight
            }

            PathLine {
                x: 0
                y: 0
            }
        }
    }

    // Dimension badge "W × H", inset inside the border's bottom-right corner.
    Rectangle {
        x: root.selX + root.selWidth - width - Theming.spacing
        y: root.selY + root.selHeight - height - Theming.spacing
        width: sizeLabel.implicitWidth + Theming.spacingLg
        height: sizeLabel.implicitHeight + Theming.spacing
        visible: root.dragging && root.selWidth > 0 && root.selHeight > 0
        color: Theming.withAlpha(Theming.inverseSurface, Theming.opacityNearFull)
        radius: Theming.radiusSm

        Text {
            id: sizeLabel

            anchors.centerIn: parent
            text: Math.round(root.selWidth) + " × " + Math.round(root.selHeight)
            color: Theming.inverseOnSurface
            font.family: Theming.fontFamilyMono
            font.pixelSize: Theming.fontSizeSmallest
        }
    }

    // Selection input: cross-cursor left-drag carves the region, right-click
    // cancels. hoverEnabled doubles as the surface-wide hover sink (gotchas §14).
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.cancelled();
                return;
            }
            root.dragging = true;
            root.pressX = mouse.x;
            root.pressY = mouse.y;
            root.curX = mouse.x;
            root.curY = mouse.y;
        }
        onPositionChanged: mouse => {
            if (!root.dragging)
                return;
            root.curX = mouse.x;
            root.curY = mouse.y;
        }
        onReleased: mouse => {
            if (!root.dragging)
                return;
            root.dragging = false;
            const width = Math.round(root.selWidth * root.monitorScale);
            const height = Math.round(root.selHeight * root.monitorScale);
            // Tiny rect = a click, not a drag — ignore it.
            if (width < 16 || height < 16)
                return;
            root.snipped(root.screen, root.monitorName, Math.round(root.selX * root.monitorScale), Math.round(root.selY * root.monitorScale), width, height);
        }
    }
}
