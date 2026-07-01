import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Modules.Drawers.Widgets.Dock
import qs.Modules.Drawers.Widgets.Launcher

// Drawers content migrated from a standalone PanelWindow into the unified shell
// surface. Renders on "matushell:shell" for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    property var shellPanel: null
    property var screen: null
    // Hitboxes exposed for the unified panel's input mask (Region { item: ... }).
    readonly property alias launcherHitbox: outsideClickCatcher
    readonly property alias dockHitbox: bottomHoverZone
    // Drives the unified panel's WlrKeyboardFocus binding.
    property bool needsKeyboardFocus: launcherActive || _pendingOpen
    // Pixels to reserve at the bottom of the screen so windows don't slide under the dock.
    // Matches the old Drawers.qml exclusiveZone formula exactly.
    readonly property int dockReservationZone: launcherActive ? -1 : (dockWidget.exclusiveZoneHeight > 0 ? dockWidget.exclusiveZoneHeight : -1)
    // --- State ---
    readonly property int _frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    property bool _pendingOpen: false
    property bool _pendingClose: false
    property bool _closingLauncher: false
    readonly property bool launcherActive: launcherLoader.item && launcherLoader.item.isOpen
    readonly property bool showDock: !launcherActive && dockWidget.isActive
    readonly property bool reveal: launcherActive || showDock
    readonly property real bulge: Theming.radiusLg
    readonly property int targetWidth: launcherActive ? Theming.dockPanelWidth : dockWidget.desiredWidth
    readonly property int targetHeight: {
        if (launcherActive) {
            return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;
        } else if (dockWidget.isActive) {
            return Theming.dockHeight;
        } else {
            if (_closingLauncher && revealProgress > 0)
                return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;

            return Theming.dockHeight;
        }
    }
    property real revealProgress: 0
    // Exposed for unified ScreenFrame background rendering (animated island dimensions)
    readonly property real islandWidth: islandContainer.width
    readonly property real islandHeight: islandContainer.height
    // Asymmetric open/close: open uses spatial spring (overshoot), close uses effects (no overshoot).
    property var _revealCurve: Theming.motionCurveDefaultEffects
    property int _revealDuration: Theming.motionDurationDefaultSpatial
    property var _sizeCurve: Theming.motionCurveDefaultEffects
    readonly property bool _animatingOpenClose: revealAnimation && revealAnimation.running
    readonly property real _revealTranslateY: {
        var maxHeight = Math.max(islandContainer.height, targetHeight) + 20;
        var baseSlide = (1 - Math.min(1, revealProgress)) * maxHeight;
        var overshoot = Math.max(0, revealProgress - 1) * Theming.panelOvershootOffset;
        return baseSlide - overshoot;
    }

    onRevealProgressChanged: {
        if (revealProgress === 0)
            _closingLauncher = false;
    }
    onLauncherActiveChanged: {
        if (reveal) {
            var dockIsWider = dockWidget.desiredWidth > Theming.dockPanelWidth;
            _sizeCurve = (launcherActive && dockIsWider) ? Theming.motionCurveFastEffects : Theming.motionCurveFastSpatial;
        } else {
            _sizeCurve = Theming.motionCurveFastEffects;
        }
        if (launcherActive) {
            _pendingOpen = true;
            _closingLauncher = false;
            Qt.callLater(function () {
                root._pendingOpen = false;
            });
        } else {
            _pendingClose = true;
            _closingLauncher = !dockWidget.isActive;
            Qt.callLater(function () {
                root._pendingClose = false;
            });
        }
    }
    onRevealChanged: {
        _revealCurve = reveal ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
        _revealDuration = reveal ? Theming.motionDurationDefaultSpatial : Theming.motionDurationFastEffects;
        if (reveal) {
            var dockIsWider = dockWidget.desiredWidth > Theming.dockPanelWidth;
            _sizeCurve = (launcherActive && dockIsWider) ? Theming.motionCurveFastEffects : Theming.motionCurveFastSpatial;
        } else {
            _sizeCurve = Theming.motionCurveFastEffects;
        }
        revealProgress = reveal ? 1 : 0;
    }
    Component.onCompleted: {
        MatusOverlays.drawersContent = root;
        _preloadTimer.start();
    }
    anchors.fill: parent
    z: 3

    Timer {
        id: _preloadTimer

        interval: 500
        onTriggered: {
            if (!launcherLoader.active)
                launcherLoader.active = true;
        }
    }

    // Outside-click catcher — closes the launcher when clicking empty space.
    // Also serves as the full-screen mask hitbox when launcher is active.
    MouseArea {
        id: outsideClickCatcher

        anchors.fill: parent
        visible: root.launcherActive
        onClicked: {
            if (launcherLoader.item)
                launcherLoader.item.close();
        }
    }

    // Dock hover + click capture zone — drives dock reveal on mouse enter
    // and serves as the positioning anchor for the island container.
    MouseArea {
        id: bottomHoverZone

        acceptedButtons: Qt.NoButton
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root._frameInset
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: root.reveal ? (root.targetHeight + 20) : (MatusConfig.dockEnabled ? 6 : 0)
        hoverEnabled: true

        // Clipped content viewport — hosts dock + launcher, slides with transform.
        Item {
            id: islandContainer

            width: root.targetWidth
            height: root.targetHeight
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            clip: true
            focus: true
            transform: Translate {
                y: root._revealTranslateY
            }

            // Dock content — fades out when launcher is active.
            Dock {
                id: dockWidget

                anchors.fill: parent
                panelScreen: root.screen
                hovered: bottomHoverZone.containsMouse
                opacity: (root.launcherActive || !dockWidget.isActive) ? 0 : 1
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }

            // Lazy-loaded launcher — activated on demand, fades in on open.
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
                opacity: root.launcherActive ? 1 : 0
                visible: opacity > 0.01
                focus: true
                onLoaded: {
                    if (_pendingCommand !== "")
                        _launcherInitTimer.start();
                }
                sourceComponent: Launcher {}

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

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }

            Behavior on width {
                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._sizeCurve
                }
            }

            Behavior on height {
                enabled: root._pendingClose

                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._sizeCurve
                }
            }
        }
    }

    // --- Global shortcuts ---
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
        function onToggleLauncher() {
            launcherLoader.toggle();
        }

        target: MatusOverlays
    }

    Behavior on revealProgress {
        NumberAnimation {
            id: revealAnimation

            duration: root._revealDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._revealCurve
        }
    }
}
