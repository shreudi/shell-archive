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
    property bool _launcherWasOpen: false

    readonly property bool isOpen: launcherLoader.item ? launcherLoader.item.isOpen : false
    readonly property real bulge: Theming.radiusLg
    readonly property int targetWidth: isOpen ? 520 : Math.max(160, dockRow.implicitWidth + Theming.spacingLg * 2)
    readonly property int targetHeight: {
        if (isOpen) {
            return launcherLoader.item ? launcherLoader.item.implicitHeight + Theming.panelPaddingLg * 2 : 400;
        }
        if (root._animatingOpenClose && root._launcherWasOpen) {
            return launcherLoader.item ? launcherLoader.item.implicitHeight + Theming.panelPaddingLg * 2 : 400;
        }
        return 52;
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
    readonly property bool dockReveal: !fullscreenActive && (MatusConfig.dockPinned || edgeHoverArea.containsMouse || !hasWindows)
    readonly property bool reveal: root.isOpen || dockReveal
    property real revealProgress: reveal ? 1.0 : 0.0
    readonly property bool _animatingOpenClose: (heightAnimation && heightAnimation.running) || (revealAnimation && revealAnimation.running)

    screen: barWindow ? barWindow.screen : null
    color: "transparent"
    WlrLayershell.namespace: "matushell:drawers"
    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.exclusiveZone: (MatusConfig.dockPinned && !root.isOpen && !fullscreenActive) ? root.targetHeight : -1
    WlrLayershell.keyboardFocus: (root.isOpen || root._pendingOpen) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 650

    mask: Region {
        Region {
            x: 0
            y: 0
            width: root.isOpen ? root.width : 0
            height: root.isOpen ? root.height : 0
        }

        Region {
            item: islandContainer
        }

        // 6px bottom trigger strip (only active when dock is hidden)
        Region {
            x: 0
            y: root.height - 6
            width: root.reveal ? 0 : root.width
            height: root.reveal ? 0 : 6
        }

        // Left curve input region
        Region {
            x: islandContainer.x - root.bulge
            y: root.height - root.bulge - (1.0 - root.revealProgress) * (islandContainer.height + 20)
            width: (root.revealProgress > 0.01 && root.bulge > 0) ? root.bulge : 0
            height: (root.revealProgress > 0.01 && root.bulge > 0) ? root.bulge : 0
        }

        // Right curve input region
        Region {
            x: islandContainer.x + islandContainer.width
            y: root.height - root.bulge - (1.0 - root.revealProgress) * (islandContainer.height + 20)
            width: (root.revealProgress > 0.01 && root.bulge > 0) ? root.bulge : 0
            height: (root.revealProgress > 0.01 && root.bulge > 0) ? root.bulge : 0
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            root._pendingOpen = false;
            root._launcherWasOpen = true;
        }
    }

    onRevealChanged: {
        MatusLogger.log("Dock", "Reveal changed to: " + reveal + " (dockReveal: " + dockReveal + ", isOpen: " + isOpen + ")");
    }

    Component.onCompleted: {
        root.visible = true;
    }

    Behavior on revealProgress {
        NumberAnimation {
            id: revealAnimation

            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.OutCubic
            onRunningChanged: {
                if (!running && !root.isOpen) {
                    root._launcherWasOpen = false;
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

    MouseArea {
        id: edgeHoverArea

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: root.reveal ? (islandContainer.height + 20) : 6
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        visible: !MatusConfig.dockPinned && !root.isOpen

        onContainsMouseChanged: {
            MatusLogger.log("Dock", "edgeHoverArea containsMouse changed to: " + containsMouse);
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
            
            // Start at bottom-left corner of the island's left curve (screen edge)
            ctx.moveTo(leftEdge - bulge, baseHeight);
            
            // Left concave curve
            ctx.arcTo(leftEdge, baseHeight, leftEdge, baseHeight - bulge, bulge);
            
            // Line up to start of top-left corner
            ctx.lineTo(leftEdge, baseHeight - clampedHeight + radius);
            
            // Top-left convex corner
            ctx.arcTo(leftEdge, baseHeight - clampedHeight, leftEdge + radius, baseHeight - clampedHeight, radius);
            
            // Line across the top to start of top-right corner
            ctx.lineTo(rightEdge - radius, baseHeight - clampedHeight);
            
            // Top-right convex corner
            ctx.arcTo(rightEdge, baseHeight - clampedHeight, rightEdge, baseHeight - clampedHeight + radius, radius);
            
            // Line down to start of right concave corner
            ctx.lineTo(rightEdge, baseHeight - bulge);
            
            // Right concave curve
            ctx.arcTo(rightEdge, baseHeight, rightEdge + bulge, baseHeight, bulge);
            
            // Extra bottom buffer to cover overshoot gaps
            var extraBottom = 100;
            ctx.lineTo(rightEdge + bulge, baseHeight + extraBottom);
            ctx.lineTo(leftEdge - bulge, baseHeight + extraBottom);
            
            ctx.closePath();
            ctx.fillStyle = bgColor;
            ctx.fill();
        }

        transform: Translate {
            y: (1.0 - root.revealProgress) * (islandContainer.height + 20)
        }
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
            y: (1.0 - root.revealProgress) * (islandContainer.height + 20)
        }

        Behavior on width {
            NumberAnimation {
                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        Behavior on height {
            id: heightBehavior

            enabled: (root._pendingOpen || root._animatingOpenClose) && root.dockReveal

            NumberAnimation {
                id: heightAnimation

                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.OutCubic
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
            if (event.name === "activespecial" || event.name === "activespecialv2") {
                Hyprland.refreshMonitors();
                Hyprland.refreshWorkspaces();
            }
        }

        target: Hyprland
    }
}
