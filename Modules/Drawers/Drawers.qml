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
    property bool _animatingOpenClose: false

    readonly property bool isOpen: launcherLoader.item ? launcherLoader.item.isOpen : false
    readonly property real bulge: Theming.radiusLg
    readonly property int targetWidth: isOpen ? 520 : Math.max(160, dockRow.implicitWidth + Theming.spacingLg * 2)
    readonly property int targetHeight: isOpen ? (launcherLoader.item ? launcherLoader.item.implicitHeight + Theming.panelPaddingLg * 2 : 400) : 52
    readonly property bool hasWindows: Hyprland.focusedWorkspace ? (Hyprland.focusedWorkspace.toplevels.values.length > 0) : false
    readonly property bool fullscreenActive: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.hasFullscreen : false
    readonly property bool reveal: {
        if (root.isOpen)
            return true;
        if (fullscreenActive)
            return false;
        return MatusConfig.dockPinned || edgeHoverArea.containsMouse || !hasWindows;
    }
    property real revealProgress: reveal ? 1.0 : 0.0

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
        root._animatingOpenClose = true;
        if (isOpen)
            root._pendingOpen = false;
    }

    Component.onCompleted: {
        root.visible = true;
    }

    Behavior on revealProgress {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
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
        height: root.reveal ? (root.targetHeight + 20) : 6
        hoverEnabled: true
        visible: !MatusConfig.dockPinned && !root.isOpen
    }

    Canvas {
        id: islandBgCanvas

        property real radius: Theming.radiusLg
        property real bulge: root.bulge
        property color bgColor: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
        property real islandWidth: islandContainer.width
        property real islandHeight: islandContainer.height

        anchors.fill: parent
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
            
            // Start at bottom-left corner of the island's left curve (screen edge)
            ctx.moveTo(leftEdge - bulge, height);
            
            // Left concave curve
            ctx.arcTo(leftEdge, height, leftEdge, height - bulge, bulge);
            
            // Line up to start of top-left corner
            ctx.lineTo(leftEdge, height - clampedHeight + radius);
            
            // Top-left convex corner
            ctx.arcTo(leftEdge, height - clampedHeight, leftEdge + radius, height - clampedHeight, radius);
            
            // Line across the top to start of top-right corner
            ctx.lineTo(rightEdge - radius, height - clampedHeight);
            
            // Top-right convex corner
            ctx.arcTo(rightEdge, height - clampedHeight, rightEdge, height - clampedHeight + radius, radius);
            
            // Line down to start of right concave corner
            ctx.lineTo(rightEdge, height - bulge);
            
            // Right concave curve
            ctx.arcTo(rightEdge, height, rightEdge + bulge, height, bulge);
            
            // Extra bottom buffer to cover overshoot gaps
            var extraBottom = 50;
            ctx.lineTo(rightEdge + bulge, height + extraBottom);
            ctx.lineTo(leftEdge - bulge, height + extraBottom);
            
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

            enabled: root._pendingOpen || root._animatingOpenClose

            NumberAnimation {
                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
                onRunningChanged: {
                    if (!running)
                        root._animatingOpenClose = false;
                }
            }
        }

        Row {
            id: dockRow

            anchors.centerIn: parent
            spacing: Theming.spacing
            opacity: root.isOpen ? 0 : 1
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
}
