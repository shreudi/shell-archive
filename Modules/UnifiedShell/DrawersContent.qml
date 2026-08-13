import QtQuick
import qs.Core
import qs.Components.Overlays
import qs.Modules.Drawers.Widgets.Dock
import qs.Modules.Drawers.Widgets.Launcher

// Drawers content migrated from a standalone PanelWindow into the unified shell
// surface. Renders on "matushell:shell" for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API & Aliases ---
    property var shellPanel: null
    property var screen: null

    readonly property alias launcherHitbox: outsideClickCatcher
    readonly property alias dockEdgeHitbox: bottomEdgeArea
    readonly property alias dockContentHitbox: islandContainer
    readonly property alias dockBufferHitbox: topBufferArea
    readonly property alias dockWidget: dockInstance

    // --- Keyboard & Space Reservation ---
    property bool needsKeyboardFocus: launcherActive || _pendingOpen
    readonly property int dockReservationZone: launcherActive ? -1 : (dockInstance.exclusiveZoneHeight > 0 ? dockInstance.exclusiveZoneHeight : -1)

    // --- Layout & Reveal State ---
    readonly property int _frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property bool launcherActive: launcherLoader.item && launcherLoader.item.isOpen
    readonly property bool showDock: !launcherActive && dockInstance.isActive
    readonly property bool reveal: launcherActive || showDock
    readonly property real bulge: Theming.radiusLg
    readonly property int targetWidth: launcherActive ? Theming.dockPanelWidth : dockInstance.desiredWidth
    readonly property int targetHeight: {
        if (launcherActive) {
            return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;
        } else if (dockInstance.isActive) {
            return Theming.dockHeight;
        } else {
            if (_closingLauncher && revealProgress > 0)
                return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;

            return Theming.dockHeight;
        }
    }
    property real revealProgress: 0
    readonly property real islandWidth: root.targetWidth
    readonly property real islandHeight: root.targetHeight
    readonly property real targetRevealProgress: reveal ? 1 : 0
    readonly property bool dockHoverZoneActive: MatusConfig.dockEnabled && (!MatusConfig.dockPinned || (MatusConfig.visualizerEnabled && MatusConfig.visualizerAutoHideDock))

    // --- Local Private State ---
    property bool _pendingOpen: false
    property bool _closingLauncher: false
    readonly property bool _dockHovered: bottomEdgeZone.hovered || contentHoverZone.hovered || topBufferZone.hovered

    // --- Functions ---
    function toggleLauncher() {
        if (launcherLoader.item) {
            launcherLoader.item.toggle();
        }
    }

    function toggleClipboard() {
        if (launcherLoader.item) {
            launcherLoader.item.toggleClipboard();
        }
    }

    function toggleCalculator() {
        if (launcherLoader.item) {
            launcherLoader.item.toggleCalculator();
        }
    }

    function toggleEmoji() {
        if (launcherLoader.item) {
            launcherLoader.item.toggleEmoji();
        }
    }

    // --- Event Handlers & Connections ---
    onRevealProgressChanged: {
        if (revealProgress === 0)
            _closingLauncher = false;
    }

    onLauncherActiveChanged: {
        if (launcherActive) {
            _pendingOpen = true;
            _closingLauncher = false;
            MatusFocusGrab.register(shellPanel);
            Qt.callLater(function () {
                root._pendingOpen = false;
            });
        } else {
            _closingLauncher = !dockInstance.isActive;
            MatusFocusGrab.unregister(shellPanel);
        }
    }

    onRevealChanged: {
        revealProgress = reveal ? 1 : 0;
    }

    Component.onCompleted: {
        MatusOverlays.drawersContent = root;
    }

    anchors.fill: parent
    z: 3

    Connections {
        function onDismissed() {
            if (root.launcherActive && launcherLoader.item) {
                launcherLoader.item.close();
            }
        }

        target: MatusFocusGrab
    }

    MouseArea {
        id: outsideClickCatcher

        anchors.fill: parent
        visible: root.launcherActive
        onClicked: {
            if (launcherLoader.item)
                launcherLoader.item.close();
        }
    }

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

    Item {
        id: islandContainer

        width: root.targetWidth
        height: islandContent.height + root._overshootBuffer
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
            y: root._overshootBuffer + (islandContent.height * (1 - root.revealProgress))
            width: parent.width
            height: root.targetHeight
            clip: true

            Dock {
                id: dockInstance

                anchors.fill: parent
                panelScreen: root.screen
                hovered: root._dockHovered
                opacity: (root.launcherActive || !dockInstance.isActive) ? 0 : 1
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }

            MatusDestroyableLoader {
                id: launcherLoader

                active: true
                asynchronous: true
                anchors.fill: parent
                opacity: root.launcherActive ? 1 : 0
                visible: opacity > 0.01
                focus: true
                sourceComponent: Launcher {}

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
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: (root.reveal && root.revealProgress < 1.0) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
                }
            }
        }

        Behavior on width {
            NumberAnimation {
                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: (root.launcherActive && dockInstance.desiredWidth > Theming.dockPanelWidth) ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
            }
        }
    }

    Item {
        id: topBufferArea

        visible: root.dockHoverZoneActive && root.reveal
        z: 9999
        anchors.bottom: islandContainer.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: Math.round(Theming.dockHeight / 2) // slight extra zone

        HoverHandler {
            id: topBufferZone
        }
    }

    Connections {
        function onToggleLauncher() {
            root.toggleLauncher();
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
