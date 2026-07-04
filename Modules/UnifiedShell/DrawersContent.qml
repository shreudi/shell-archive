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
    // Three separate zones mirror the bar's HoverHandler-in-Item pattern (bottom-anchored
    // so top/bottom are inverted: edge strip is at the bottom, buffer is above the content).
    readonly property alias launcherHitbox: outsideClickCatcher
    readonly property alias dockEdgeHitbox: bottomEdgeArea
    readonly property alias dockContentHitbox: islandContainer
    readonly property alias dockBufferHitbox: topBufferArea
    readonly property alias dockWidget: dockWidget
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
    readonly property real islandWidth: root.targetWidth
    readonly property real islandHeight: root.targetHeight
    // Instant reveal target (0 or 1) for parallel animation in ScreenFrameContent (avoids cross-FBO lag).
    readonly property real targetRevealProgress: reveal ? 1 : 0
    // Hover zones active when dock can be revealed by hover (enabled and not pinned).
    readonly property bool dockHoverZoneActive: MatusConfig.dockEnabled && !MatusConfig.dockPinned
    // Combined hover state from all three zones — drives Dock.hovered.
    readonly property bool _dockHovered: bottomEdgeZone.hovered || contentHoverZone.hovered || topBufferZone.hovered

    onRevealProgressChanged: {
        if (revealProgress === 0)
            _closingLauncher = false;
    }
    onLauncherActiveChanged: {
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

    // === Dock hover zones (HoverHandler-in-Item pattern, mirrored from BarContent) ===

    // Bottom edge strip — reveal trigger when dock is hidden, and frame-ring hover
    // keeper when revealed. Analogous to bar's topHoverArea. Height shrinks to just
    // the frame inset when revealed so it covers only the area below islandContainer
    // (frame ring zone) — no overlap with dock buttons above it.
    Item {
        id: bottomEdgeArea

        visible: root.dockHoverZoneActive
        z: 9999
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: root.reveal ? root._frameInset : (root._frameInset + 6)

        HoverHandler {
            id: bottomEdgeZone
        }
    }

    // Clipped content viewport — hosts dock + launcher, clips to revealProgress.
    // Content HoverHandler keeps dock revealed while the user interacts with it.
    Item {
        id: islandContainer

        width: root.targetWidth
        height: islandContent.height + Theming.panelOvershootBuffer
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root._frameInset
        anchors.horizontalCenter: parent.horizontalCenter
        clip: true
        focus: true

        HoverHandler {
            id: contentHoverZone
        }

        Item {
            id: islandContent

            x: 0
            y: Theming.panelOvershootBuffer + (islandContent.height * (1 - root.revealProgress))
            width: parent.width
            height: root.targetHeight
            clip: true

            // Dock content — fades out when launcher is active.
            Dock {
                id: dockWidget

                anchors.fill: parent
                panelScreen: root.screen
                hovered: root._dockHovered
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

            Behavior on height {
                NumberAnimation {
                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    // Use default effects (no overshoot) during open reveal,
                    // and default spatial (overshoot) during close and results filtering.
                    easing.bezierCurve: (root.reveal && root.revealProgress < 1.0) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
                }
            }
        }

        Behavior on width {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                // Downgrade to effects curve when shrinking (dock -> launcher) to prevent inward overshoot (ONLY WHEN Dock width > Launcher)
                // Keep spatial overshoot when expanding back (launcher -> dock).
                easing.bezierCurve: (root.launcherActive && dockWidget.desiredWidth > Theming.dockPanelWidth) ? Theming.motionCurveDefaultEffects : Theming.motionCurveFastSpatial
            }
        }
    }

    // Top buffer zone — prevents accidental close when mouse drifts above dock content.
    // Analogous to bar's bottomHoverArea; only active when dock is revealed and hover-revealable.
    Item {
        id: topBufferArea

        visible: root.dockHoverZoneActive && root.reveal
        z: 9999
        anchors.bottom: islandContainer.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: Theming.dockHeight

        HoverHandler {
            id: topBufferZone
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

            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.launcherActive ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }
}
