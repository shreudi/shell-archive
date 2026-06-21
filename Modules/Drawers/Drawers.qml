import "Widgets/Dock"
import "Widgets/Launcher"
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components

PanelWindow {
    id: root

    property var barWindow: null
    property bool _pendingOpen: false
    property bool _pendingClose: false
    property bool _closingLauncher: false // true if closing launcher in standalone mode (no dock)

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
            // Standalone mode, closing or closed.
            // Keep the height of the launcher while animating closed so the slide down is calculated correctly.
            if (_closingLauncher && revealProgress > 0) {
                return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;
            }
            return Theming.dockHeight;
        }
    }
    property real revealProgress: 0.0

    // Asymmetric open/close: open uses spatial spring (overshoot), close uses effects (no overshoot).
    // Set imperatively in onRevealChanged BEFORE revealProgress changes so the Behavior reads the right curve.
    // See docs/ui/motion-and-shapes.md section 5.1
    property var _revealCurve: Theming.motionCurveDefaultEffects
    property int _revealDuration: Theming.motionDurationDefaultSpatial
    property var _sizeCurve: Theming.motionCurveDefaultEffects
    readonly property bool _animatingOpenClose: revealAnimation && revealAnimation.running
    // Overshoot is a FIXED pixel offset, not proportional to panel height.
    // Without this, standalone launcher (~420px) overshoots 8x more than dock (~52px).
    // See docs/ui/motion-and-shapes.md section 5.2
    readonly property real _revealTranslateY: {
        var maxHeight = Math.max(islandContainer.height, targetHeight) + 20
        var baseSlide = (1.0 - Math.min(1.0, revealProgress)) * maxHeight
        var overshoot = Math.max(0, revealProgress - 1.0) * Theming.panelOvershootOffset
        return baseSlide - overshoot
    }

    screen: barWindow ? barWindow.screen : null
    color: "transparent"
    WlrLayershell.namespace: "matushell:drawers"
    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.exclusiveZone: (!launcherActive && dockWidget.exclusiveZoneHeight > 0) ? dockWidget.exclusiveZoneHeight : -1
    WlrLayershell.keyboardFocus: (launcherActive || _pendingOpen) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 650

    // Full-screen input region when launcher is open — captures outside-clicks
    // so they close the launcher instead of falling through to windows below.
    mask: Region {
        Region {
            x: 0
            y: 0
            width: launcherActive ? root.width : 0
            height: launcherActive ? root.height : 0
        }

        // Dock hover + content (mask IS the hover detector — prevents feedback loop)
        Region {
            item: bottomHoverZone
        }
    }

    onRevealProgressChanged: {
        if (revealProgress === 0.0) {
            _closingLauncher = false;
        }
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
            Qt.callLater(function() {
                root._pendingOpen = false;
            });
        } else {
            _pendingClose = true;
            // Standalone close: keep launcher height during slide-down if dock is inactive
            _closingLauncher = !dockWidget.isActive;
            Qt.callLater(function() {
                root._pendingClose = false;
            });
        }
    }

    onRevealChanged: {
        // Reveal uses Default spatial (mild overshoot, y-control 1.21) — subtle
        // bounce without the extreme bottom-edge gap of Fast spatial (1.67).
        // The heavy bounce of the launcher actually comes from the content's
        // repopulate height animation (layered on top of this translation).
        // Size uses Fast spatial on open (consistent spring on width growth) and
        // Fast effects on close (no overshoot, reaches zero smoothly).
        // See docs/ui/motion-and-shapes.md section 5.1
        _revealCurve = reveal ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
        _revealDuration = reveal ? Theming.motionDurationDefaultSpatial : Theming.motionDurationFastEffects;
        
        if (reveal) {
            var dockIsWider = dockWidget.desiredWidth > Theming.dockPanelWidth;
            _sizeCurve = (launcherActive && dockIsWider) ? Theming.motionCurveFastEffects : Theming.motionCurveFastSpatial;
        } else {
            _sizeCurve = Theming.motionCurveFastEffects;
        }
        
        revealProgress = reveal ? 1.0 : 0.0;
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

    Behavior on revealProgress {
        NumberAnimation {
            id: revealAnimation

            duration: root._revealDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._revealCurve
        }
    }

    // Outside-click catcher — closes the launcher when clicking empty space.
    MouseArea {
        anchors.fill: parent
        visible: launcherActive
        onClicked: {
            if (launcherLoader.item)
                launcherLoader.item.close();
        }
    }

    // Dynamic island background — built from native hardware-accelerated shapes
    // to avoid Canvas-to-FBO alpha blending artifacts (white edges).
    Item {
        id: islandVisuals

        property real islandRadius: Theming.radiusLg
        property real bulge: root.bulge
        property color bgColor: "transparent" // this is the actual rectangle and its transparent
        property real islandWidth: islandContainer.width
        property real islandHeight: Math.max(islandRadius + bulge, islandContainer.height)

        width: islandWidth + (bulge * 2)
        height: islandHeight + 100
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -100
        anchors.horizontalCenter: parent.horizontalCenter

        transform: Translate {
            y: root._revealTranslateY
        }

        // 1. The Silhouette Mask (The masked rectangle that looks like the island shape, including the bulge) — this is what creates the smooth rounded corners and the bulge without jagged edges.
        Item {
            id: islandMask
            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true

            ClippingRectangle {
                id: islandMainBody
                width: islandVisuals.islandWidth
                height: parent.height
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                antialiasing: true
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                topLeftRadius: islandVisuals.islandRadius
                topRightRadius: islandVisuals.islandRadius
                bottomLeftRadius: 0
                bottomRightRadius: 0
            }

            RoundCorner {
                corner: RoundCorner.CornerEnum.BottomRight
                implicitSize: islandVisuals.bulge
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 100
                anchors.right: islandMainBody.left
            }

            Rectangle {
                width: islandVisuals.bulge
                height: 100
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                anchors.bottom: parent.bottom
                anchors.right: islandMainBody.left
            }

            RoundCorner {
                corner: RoundCorner.CornerEnum.BottomLeft
                implicitSize: islandVisuals.bulge
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 100
                anchors.left: islandMainBody.right
            }

            Rectangle {
                width: islandVisuals.bulge
                height: 100
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                anchors.bottom: parent.bottom
                anchors.left: islandMainBody.right
            }
        }

        ShaderEffectSource {
            id: islandMaskTexture
            sourceItem: islandMask
            hideSource: true
            live: true
        }

        // 2. The Real Background (Transparent Color + Mask + Shadow)
        // this adds that smooth shadow behind it
        Rectangle {
            anchors.fill: parent
            color: islandVisuals.bgColor

            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: islandMaskTexture
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0, 0, 0, 0.5)
                shadowVerticalOffset: 0
                shadowHorizontalOffset: 0
            }
        }
    }

    // Dock hover + click capture zone — drives dock reveal on mouse enter
    // and serves as the positioning anchor for the island container.
    MouseArea {
        id: bottomHoverZone

        acceptedButtons: Qt.NoButton
        anchors.bottom: parent.bottom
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

            Behavior on width {
                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._sizeCurve
                }
            }

            Behavior on height {
                // Only animate the launcher→dock height shrink on close.
                // During open and content-driven changes (typing), height follows
                // targetHeight via plain binding — no double animation (section 5.3).
                // _pendingClose is true for one tick (cleared by Qt.callLater);
                // the animation continues after the Behavior disables.
                enabled: root._pendingClose

                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._sizeCurve
                }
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
                opacity: launcherActive ? 1 : 0
                visible: opacity > 0.01
                focus: true
                onLoaded: {
                    if (_pendingCommand !== "")
                        _launcherInitTimer.start();
                }
                sourceComponent: Launcher {}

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

    // Global shortcut: toggle app launcher.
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

    // Global shortcut: toggle clipboard manager.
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

    // Global shortcut: toggle calculator.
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

    // Global shortcut: toggle emoji picker.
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
