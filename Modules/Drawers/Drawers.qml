import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components
import "../Launcher"
import "Components"

PanelWindow {
    id: root

    property var barWindow: null
    property bool _pendingOpen: false
    property bool _pendingClose: false
    property bool _standaloneMode: false
    property bool _standaloneOpening: false
    property bool _standaloneClosePending: false
    property int _lastLauncherHeight: 400

    readonly property int _dockHeight: Theming.dockHeight
    readonly property int _standaloneMinHeight: 8 * Theming.rowHeightTall + Theming.spacingMd + Theming.rowHeight + Theming.panelPaddingLg * 2

    readonly property bool isOpen: launcherLoader.item ? launcherLoader.item.isOpen : false
    readonly property real bulge: Theming.radiusLg
    readonly property int targetWidth: isOpen ? Theming.dockPanelWidth : Math.max(Theming.dockMinWidth, dockRow.implicitWidth + Theming.spacingLg * 2)
    readonly property int targetHeight: {
        if (isOpen) {
            var h = launcherLoader.item ? launcherLoader.item.implicitHeight + Theming.panelPaddingLg * 2 : 400;
            if (_standaloneMode && _standaloneOpening)
                return Math.max(h, _standaloneMinHeight);
            return h;
        }
        if (_standaloneMode && _standaloneClosePending)
            return _lastLauncherHeight;
        return _dockHeight;
    }

    readonly property var currentMonitor: Hyprland.monitorFor(root.screen)
    readonly property string visibleSpecialWorkspaceName: {
        if (!currentMonitor || !currentMonitor.lastIpcObject)
            return "";
        let sp = currentMonitor.lastIpcObject.specialWorkspace;
        return (sp && sp.name) ? sp.name : "";
    }
    readonly property var specialWorkspace: {
        if (visibleSpecialWorkspaceName === "")
            return null;
        let wsValues = Hyprland.workspaces.values;
        for (let i = 0; i < wsValues.length; i++) {
            if (wsValues[i].name === visibleSpecialWorkspaceName) {
                return wsValues[i];
            }
        }
        return null;
    }
    readonly property bool hasWindows: {
        if (specialWorkspace) {
            return specialWorkspace.toplevels.values.length > 0;
        }
        return Hyprland.focusedWorkspace ? (Hyprland.focusedWorkspace.toplevels.values.length > 0) : false;
    }
    readonly property bool fullscreenActive: {
        if (specialWorkspace) {
            return specialWorkspace.hasFullscreen;
        }
        return Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.hasFullscreen : false;
    }
    readonly property bool dockReveal: !fullscreenActive && (MatusConfig.dockPinned || dockMouseArea.containsMouse || !hasWindows)
    readonly property bool reveal: root.isOpen || dockReveal
    property real revealProgress: reveal ? 1.0 : 0.0
    readonly property bool _animatingOpenClose: (heightAnimation && heightAnimation.running) || (revealAnimation && revealAnimation.running)

    screen: barWindow ? barWindow.screen : null
    color: "transparent"
    WlrLayershell.namespace: "matushell:drawers"
    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.exclusiveZone: (MatusConfig.dockPinned && !root.isOpen && !fullscreenActive) ? root._dockHeight : -1
    WlrLayershell.keyboardFocus: (root.isOpen || root._pendingOpen) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 650

    mask: Region {
        // Full-screen click-through when launcher is open
        Region {
            x: 0
            y: 0
            width: root.isOpen ? root.width : 0
            height: root.isOpen ? root.height : 0
        }

        // Dock hover + content (mask IS the hover detector — prevents feedback loop)
        Region {
            item: dockMouseArea
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            _standaloneMode = !dockReveal;
            if (_standaloneMode) {
                _standaloneOpening = true;
                _clearStandaloneOpeningTimer.start();
            }
            Qt.callLater(function() {
                root._pendingOpen = false;
            });
        } else {
            if (launcherLoader.item)
                _lastLauncherHeight = launcherLoader.item.implicitHeight + Theming.panelPaddingLg * 2;
            if (_standaloneMode)
                _standaloneClosePending = true;
            root._pendingClose = true;
            Qt.callLater(function() {
                root._pendingClose = false;
            });
        }
    }

    onRevealChanged: {
        MatusLogger.log("Dock", "Reveal changed to: " + reveal + " (dockReveal: " + dockReveal + ", isOpen: " + isOpen + ")");
    }

    Component.onCompleted: {
        root.visible = true;
        _preloadTimer.start();
    }

    Timer {
        id: _preloadTimer

        interval: 500
        onTriggered: {
            if (!launcherLoader.active)
                launcherLoader.active = true;
        }
    }

    Timer {
        id: _clearStandaloneOpeningTimer

        interval: Theming.motionDurationFastSpatial * 0.15 + Theming.motionDurationDefaultSpatial + 50
        onTriggered: root._standaloneOpening = false
    }

    Behavior on revealProgress {
        NumberAnimation {
            id: revealAnimation

            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
            onRunningChanged: {
                if (!running && root._standaloneClosePending) {
                    root._standaloneClosePending = false;
                    root._standaloneMode = false;
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: root.isOpen
        onClicked: {
            if (launcherLoader.item)
                launcherLoader.item.close();
        }
    }

    Canvas {
        id: islandBgCanvas

        property real radius: Theming.radiusLg
        property real bulge: root.bulge
        property color bgColor: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
        property real islandWidth: islandContainer.width
        property real islandHeight: islandContainer.height

        width: parent.width
        height: parent.height + 100
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        antialiasing: true

        onBgColorChanged: requestPaint()
        onRadiusChanged: requestPaint()
        onBulgeChanged: requestPaint()
        onIslandWidthChanged: requestPaint()
        onIslandHeightChanged: requestPaint()

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.beginPath();

            var centerX = width / 2;
            var halfW = islandWidth / 2;
            var leftEdge = centerX - halfW;
            var rightEdge = centerX + halfW;
            var clampedHeight = Math.max(radius + bulge, islandHeight);
            var baseHeight = parent.height;

            ctx.moveTo(leftEdge - bulge, baseHeight);
            ctx.arcTo(leftEdge, baseHeight, leftEdge, baseHeight - bulge, bulge);
            ctx.lineTo(leftEdge, baseHeight - clampedHeight + radius);
            ctx.arcTo(leftEdge, baseHeight - clampedHeight, leftEdge + radius, baseHeight - clampedHeight, radius);
            ctx.lineTo(rightEdge - radius, baseHeight - clampedHeight);
            ctx.arcTo(rightEdge, baseHeight - clampedHeight, rightEdge, baseHeight - clampedHeight + radius, radius);
            ctx.lineTo(rightEdge, baseHeight - bulge);
            ctx.arcTo(rightEdge, baseHeight, rightEdge + bulge, baseHeight, bulge);

            var extraBottom = 100;
            ctx.lineTo(rightEdge + bulge, baseHeight + extraBottom);
            ctx.lineTo(leftEdge - bulge, baseHeight + extraBottom);

            ctx.closePath();
            ctx.fillStyle = bgColor;
            ctx.fill();
        }

        transform: Translate {
            y: (1.0 - root.revealProgress) * (Math.max(islandContainer.height, root.targetHeight) + 20)
        }
    }

    MouseArea {
        id: dockMouseArea

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: root.reveal ? (root.targetHeight + 20) : 6
        hoverEnabled: true

        onContainsMouseChanged: {
            MatusLogger.log("Dock", "dockMouseArea containsMouse: " + containsMouse);
        }

        Item {
            id: islandContainer

            width: root.targetWidth
            height: root.targetHeight
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            clip: true
            focus: true
            transform: Translate {
                y: (1.0 - root.revealProgress) * (Math.max(islandContainer.height, root.targetHeight) + 20)
            }

            Behavior on width {
                NumberAnimation {
                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }

            Behavior on height {
                id: heightBehavior

                enabled: !root._standaloneMode && (root._pendingOpen || root._pendingClose || root._animatingOpenClose)

                NumberAnimation {
                    id: heightAnimation

                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }

            Row {
                id: dockRow

                anchors.centerIn: parent
                spacing: Theming.spacing
                opacity: (root.isOpen || !root.dockReveal) ? 0 : 1
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }

                Repeater {
                    model: MatusTaskbarService.apps

                    delegate: DockAppButton {
                        required property var modelData

                        appToplevel: modelData
                    }
                }
            }

            Item {
                id: contentFrame

                width: parent.width
                height: parent.height
                anchors.bottom: parent.bottom
                clip: true
                focus: true

                Loader {
                    id: launcherLoader

                    property string _pendingCommand: ""

                    function toggle() {
                        if (!active) {
                            _pendingCommand = "launcher";
                            active = true;
                        } else if (item) {
                            item.toggle();
                        }
                    }

                    active: false
                    anchors.fill: parent
                    opacity: root.isOpen ? 1 : 0
                    visible: opacity > 0.01
                    focus: true
                    onLoaded: {
                        if (_pendingCommand !== "")
                            _launcherInitTimer.start();
                    }
                    sourceComponent: Launcher {
                        barWindow: root.barWindow
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
                    }

                    Timer {
                        id: _launcherInitTimer

                        interval: 16
                        onTriggered: {
                            if (launcherLoader.item) {
                                var cmd = launcherLoader._pendingCommand;
                                launcherLoader._pendingCommand = "";
                                if (cmd === "launcher")
                                    launcherLoader.item.toggle();
                                else if (cmd === "clipboard")
                                    launcherLoader.item.toggleClipboard();
                                else if (cmd === "calculator")
                                    launcherLoader.item.toggleCalculator();
                                else if (cmd === "emoji")
                                    launcherLoader.item.toggleEmoji();
                            }
                        }
                    }
                }
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: {
            if (!launcherLoader.active) {
                root._pendingOpen = true;
                launcherLoader.toggle();
            } else if (launcherLoader.item) {
                launcherLoader.item.toggle();
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "clipboard"
        description: "Toggle clipboard manager"
        onPressed: {
            if (!launcherLoader.active) {
                root._pendingOpen = true;
                launcherLoader._pendingCommand = "clipboard";
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleClipboard();
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "calculator"
        description: "Toggle calculator"
        onPressed: {
            if (!launcherLoader.active) {
                root._pendingOpen = true;
                launcherLoader._pendingCommand = "calculator";
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleCalculator();
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "emoji"
        description: "Toggle emoji picker"
        onPressed: {
            if (!launcherLoader.active) {
                root._pendingOpen = true;
                launcherLoader._pendingCommand = "emoji";
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleEmoji();
            }
        }
    }

    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                workspaceRefreshDebounce.schedule();

        }

        target: Hyprland
    }

    // Hyprland fires activespecial in bursts during workspace animations —
    // debounce to avoid redundant IPC refreshes.
    MatusDebounce {
        id: workspaceRefreshDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }
}
