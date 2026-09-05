import QtQuick
import qs.Core
import qs.Components.Overlays
import qs.Modules.Drawers.Widgets.Dock
import qs.Modules.Drawers.Widgets.Launcher

// Dock + launcher drawer content on the unified "matushell:shell" surface.
// Owns reveal geometry and exposes hover hitboxes consumed by ShellMask.
// Single instance, gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null
    property var screen: null

    // --- Hitbox Aliases (consumed by ShellMask) ---
    readonly property alias launcherHitbox: outsideClickCatcher
    readonly property alias dockEdgeHitbox: bottomEdgeArea
    readonly property alias dockContentHitbox: drawerViewport
    readonly property alias dockBufferHitbox: topBufferArea
    readonly property alias dockPreviewHitbox: dockPreview
    readonly property alias dockWidget: dockInstance

    // --- Preview Contract (consumed by DockPreviewBackground + ShellMask) ---
    // DrawersContent fills the window, so these coordinates are window
    // coordinates — the same space DockPreviewBackground paints in.
    readonly property bool previewBgVisible: dockPreview.shown
    readonly property real previewBgX: dockPreview.x
    readonly property real previewBgY: dockPreview.y
    readonly property real previewBgWidth: dockPreview.width
    readonly property real previewBgHeight: dockPreview.height

    // --- Keyboard & Space Reservation ---
    property bool needsKeyboardFocus: launcherActive || pendingOpen
    readonly property int dockReservationZone: launcherActive ? -1 : (dockInstance.exclusiveZoneHeight > 0 ? dockInstance.exclusiveZoneHeight : -1)

    // --- Layout & Reveal State ---
    // Lifts the drawer off the screen edge in connected mode so it clears the frame ring.
    readonly property int frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    // Hidden travel below the visible drawer so overshoot animations never clip.
    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    // Bottom paint headroom so connected-mode running dots can overhang the
    // dock's bottom edge without being clipped by the viewport.
    readonly property int dotOverhangBuffer: MatusConfig.barMode === "connected" ? 4 * Theming.paddingMultiplier : 0
    readonly property bool launcherActive: launcherLoader.item && launcherLoader.item.isOpen
    readonly property bool showDock: !launcherActive && dockInstance.isActive
    readonly property bool dockHoverZoneActive: MatusConfig.dockEnabled && (!MatusConfig.dockPinned || (MatusConfig.visualizerEnabled && MatusConfig.visualizerAutoHideDock))
    readonly property real roundedCornerRadius: Theming.bulgeSizeSm

    // Instant reveal target — DrawerBackground binds an animated mirror to this
    // (see its drawerRevealProgress Behavior for the cross-FBO rationale).
    readonly property bool reveal: launcherActive || showDock
    property real revealProgress: 0
    readonly property real targetRevealProgress: reveal ? 1 : 0
    readonly property int targetWidth: launcherActive ? Theming.dockPanelWidth : dockInstance.desiredWidth
    readonly property int targetHeight: {
        if (launcherActive) {
            return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;
        } else if (dockInstance.isActive) {
            return Theming.dockHeight;
        } else {
            // Standalone close retention: keep the launcher height while the
            // slide-down plays so the drawer doesn't snap to dock size mid-flight.
            if (closingLauncher && revealProgress > 0)
                return launcherLoader.item ? launcherLoader.item.implicitHeight : 400;

            return Theming.dockHeight;
        }
    }

    // --- Local State ---
    property bool pendingOpen: false
    property bool closingLauncher: false
    readonly property bool dockHovered: bottomEdgeZone.hovered || contentHoverZone.hovered || topBufferZone.hovered || dockPreview.hovered

    // --- Functions ---
    function toggleLauncher() {
        launcherLoader.toggle();
    }

    // Deep-link toggle into a launcher command's view (see LauncherCommands).
    function toggleCommand(name) {
        launcherLoader.toggleAs("toggleCommand", [name]);
    }

    // --- Event Handlers & Connections ---
    onRevealProgressChanged: {
        if (revealProgress === 0)
            closingLauncher = false;
    }

    onLauncherActiveChanged: {
        if (launcherActive) {
            pendingOpen = true;
            closingLauncher = false;
            MatusFocusGrab.register(shellPanel);
            Qt.callLater(function () {
                root.pendingOpen = false;
            });
        } else {
            closingLauncher = !dockInstance.isActive;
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

    // Full-screen click catcher — active only while the launcher is open.
    MouseArea {
        id: outsideClickCatcher

        anchors.fill: parent
        visible: root.launcherActive
        onClicked: {
            if (launcherLoader.item)
                launcherLoader.item.close();
        }
    }

    // Bottom-edge reveal trigger strip, sized to the frame-ring zone only.
    Item {
        id: bottomEdgeArea

        visible: root.dockHoverZoneActive
        z: 9999
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: root.reveal ? root.frameInset : (root.frameInset + 6)

        HoverHandler {
            id: bottomEdgeZone
        }
    }

    // Clipped drawer viewport — hosts dock + launcher, slides content by revealProgress.
    Item {
        id: drawerViewport

        width: root.targetWidth
        height: drawerContent.height + root.overshootBuffer + root.dotOverhangBuffer
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.frameInset - root.dotOverhangBuffer
        anchors.horizontalCenter: parent.horizontalCenter
        clip: true
        focus: true

        HoverHandler {
            id: contentHoverZone

            // Mask region 6 only exposes the viewport while revealed; mirror that
            // here so full-surface input during popups can't act as a phantom
            // reveal zone (the mask drops to null while any popout is open).
            enabled: root.reveal
        }

        Item {
            id: drawerContent

            x: 0
            y: root.overshootBuffer + (drawerContent.height + root.dotOverhangBuffer) * (1 - root.revealProgress)
            width: parent.width
            height: root.targetHeight

            Dock {
                id: dockInstance

                anchors.fill: parent
                panelScreen: root.screen
                hovered: root.dockHovered
                previewCardHovered: dockPreview.hovered
                opacity: (root.launcherActive || !dockInstance.isActive) ? 0 : 1
                visible: opacity > 0.01

                onLauncherRequested: root.toggleLauncher()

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

                retainOnClose: true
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

    // Anti-close buffer above the dock — prevents accidental close on upward drift.
    Item {
        id: topBufferArea

        visible: root.dockHoverZoneActive && root.reveal
        z: 9999
        anchors.bottom: drawerViewport.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: Math.round(Theming.dockHeight / 2)

        HoverHandler {
            id: topBufferZone
        }
    }

    // Dock hover preview content — hosted above the clipped viewport so the
    // card can extend past the drawer's top edge; z sits above topBufferArea
    // so its hover handle isn't shadowed (gotchas §10). y binds manually
    // (drawerContent is a grandchild — QML anchors only accept parent or
    // sibling) to the dock's visual top; it has no Behavior of its own, so
    // it tracks the animated implicitHeight — the reveal/hide IS the height
    // morph (card grows up out of the dock on open, cards fade on close).
    // x clamps with corner-size margins so the concave junction flares stay
    // inside the viewport. The background card mirrors it in ShellBackgrounds
    // via the previewBg* contract.
    DockPreview {
        id: dockPreview

        z: 10001
        y: drawerViewport.y + drawerContent.y - height
        x: {
            const margin = Theming.spacing + Theming.bulgeSizeSm;
            const desired = drawerViewport.x + dockInstance.previewAnchorX - width / 2;
            const minX = drawerViewport.x + margin;
            const maxX = drawerViewport.x + drawerViewport.width - width - margin;
            return Math.max(minX, Math.min(desired, Math.max(minX, maxX)));
        }
        app: root.reveal ? dockInstance.previewApp : null
        // Width cap: largest whole-card count that fits the dock width (so
        // the card is never wider than the dock, and a fitting row centers
        // exactly). Position is the x clamp's job — the hovered icon's
        // offset only slides the card, it must not shrink it.
        maxWidth: {
            const m = Theming.spacing + Theming.bulgeSizeSm;
            const room = drawerViewport.width - 2 * m;
            const p = dockPreview.cardPadding;
            const t = dockPreview.thumbWidth;
            const n = Math.max(1, Math.floor((room - p) / (t + p)));
            return n * t + (n + 1) * p;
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
            duration: root.revealProgress > root.targetRevealProgress ? Theming.motionDurationFastEffects : Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.launcherActive ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects
        }
    }
}
