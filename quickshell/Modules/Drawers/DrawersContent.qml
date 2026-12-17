import "../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Dock
import qs.Modules.Drawers.Launcher

// Dock + launcher drawer content on the unified "matushell:shell" surface.
// Owns reveal geometry and exposes hover hitboxes consumed by ShellMask.
// Single instance, gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null
    property var screen: null
    property var deforms: null

    // --- Hitbox Aliases (consumed by ShellMask) ---
    readonly property alias launcherHitbox: outsideClickCatcher
    readonly property alias dockEdgeHitbox: bottomEdgeArea
    readonly property alias dockContentHitbox: drawerViewport
    readonly property alias dockBufferHitbox: topBufferArea
    readonly property alias dockWidget: dockInstance
    readonly property alias isSlide: drawerMotion.isSlide

    // Mask items consumed by ShellMask: null while inactive, so the
    // active-time predicates live here beside the reveal state they read.
    readonly property Item launcherMaskItem: launcherActive ? outsideClickCatcher : null
    readonly property Item dockEdgeMaskItem: dockHoverZoneActive ? bottomEdgeArea : null
    readonly property Item dockContentMaskItem: reveal ? drawerViewport : null
    readonly property Item dockBufferMaskItem: dockHoverZoneActive && reveal ? topBufferArea : null
    readonly property Item dockPreviewMaskItem: dockPreview.shown ? dockPreview : null

    // --- Preview Contract (consumed by DockPreviewBackground + ShellMask) ---
    // DrawersContent fills the window, so these coordinates are window
    // coordinates
    readonly property bool previewBgVisible: dockPreview.bgVisible
    readonly property real previewBgX: dockPreview.bgX
    readonly property real previewBgY: dockPreview.bgY
    readonly property real previewBgWidth: dockPreview.bgWidth
    readonly property real previewBgHeight: dockPreview.bgHeight
    readonly property real previewFloatOffsetY: dockPreview.floatOffsetY

    // --- Keyboard & Space Reservation ---
    property bool needsKeyboardFocus: launcherActive
    // Float mode reserves frameInset (margin + frame-ring thickness), not just the margin, so
    // tiled windows never overlap the lifted dock's top strip in bar-connected x dock-float.
    readonly property int dockReservationZone: morphLauncherActive ? -1 : (dockInstance.exclusiveZoneHeight > 0 ? dockInstance.exclusiveZoneHeight + root.frameInset : -1)

    // --- Layout & Reveal State ---
    // Lifts the drawer off the screen edge: frame-ring clearance in connected
    // mode, float edge margin in float mode.
    readonly property bool isBottom: MatusConfig.bar.position === "bottom"
    readonly property bool dockAtTop: isBottom
    readonly property int frameInset: (MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0) + (MatusConfig.dock.mode === "float" ? MatusConfig.dock.floatEdgeMargin : 0)
    // Hidden travel below the visible drawer so overshoot animations never clip.
    readonly property int overshootBuffer: MatusConfig.animation.overshootEnabled ? MatusMotion.panelOvershootBuffer : 0
    readonly property bool isFloat: MatusConfig.dock.mode === "float"
    // Motion comes from DrawerMotion (latched at open): Morph for dock
    // presents, Slide for dock-less slide-outs. Slide rendering follows
    // the live isFloat config, not the latched motion.
    // Float slide reveal: whole clipped viewport translates off/on the edge.
    // The float capsule always uses this; connected chrome uses the
    // curtain below (mirrors bar float acrossOffset).
    // Consumes the animated drawerContent.height (not instant panelHeight)
    // so content and the background capsule — which translates by the
    // identically-animated panelHeight — stay glued
    // during launcher open/close height transitions.
    readonly property real floatTranslateY: (dockAtTop ? -1 : 1) * (1 - Math.min(1, revealProgress)) * (drawerContent.height + frameInset + Math.round(10 * Theming.paddingMultiplier))
    // Bottom paint headroom so connected-mode running dots can overhang the
    // dock's bottom edge without being clipped by the viewport.
    readonly property int dotOverhangBuffer: Theming.dockConnectedYOffset
    readonly property bool isSpotlight: MatusConfig.launcher.mode === "spotlight"
    readonly property Loader _activeLauncherLoader: isSpotlight ? spotlightLoader : launcherLoader
    readonly property bool launcherActive: Boolean(_activeLauncherLoader.item && _activeLauncherLoader.item.isOpen)
    readonly property bool morphLauncherActive: !isSpotlight && launcherActive
    readonly property bool spotlightActive: isSpotlight && launcherActive
    readonly property bool showDock: !morphLauncherActive && dockInstance.isActive
    readonly property bool dockHoverZoneActive: MatusConfig.dock.enabled && !MatusEditMode.presented && (!MatusConfig.dock.pinned || dockInstance.visHideDock)
    readonly property real roundedCornerRadius: MatusConfig.dock.roundCornerRadius

    // Instant reveal target — DrawerBackground binds to the animated
    // revealProgress below, so content and background share one clock.
    readonly property bool reveal: {
        if (MatusLockService.locked || MatusLockService.lockPending)
            return false
        if (MatusEditMode.active)
            return MatusEditMode.showDock && MatusConfig.dock.enabled && MatusTaskbarService.apps.length > 0
        return morphLauncherActive || showDock
    }
    property bool _ready: false
    property int _revealDuration: MatusMotion.durationDefaultSpatial
    property var _revealCurve: MatusMotion.curveDefaultSpatial
    property real revealProgress: 0
    // Keep reveal deformation through spatial overshoot, which can cross 1 before settling.
    readonly property bool revealAnimating: revealAnimation.running
    property real orientationOffsetX: 0
    // Panel size: dock width/height at rest, launcher view size while open
    // or sliding out (clamped to the screen for wide views).
    readonly property int panelWidth: {
        if (!morphLauncherActive && !drawerMotion.isSlide)
            return dockInstance.desiredWidth
        if (!morphLauncherActive && drawerMotion.slideWidth > 0) {
            const maxSlideW = screen ? screen.width - 2 * (frameInset + Theming.spacingXl) : 0
            return maxSlideW > 0 ? Math.min(drawerMotion.slideWidth, maxSlideW) : drawerMotion.slideWidth
        }
        const desired = launcherLoader.item ? launcherLoader.item.implicitWidth : Theming.dockPanelWidth
        const maxW = screen ? screen.width - 2 * (frameInset + Theming.spacingXl) : 0
        return maxW > 0 ? Math.min(desired, maxW) : desired
    }
    readonly property int panelHeight: {
        if (morphLauncherActive)
            return launcherLoader.item ? launcherLoader.item.implicitHeight : 400
        if (drawerMotion.isSlide)
            return drawerMotion.slideHeight > 0 ? drawerMotion.slideHeight : (launcherLoader.item ? launcherLoader.item.implicitHeight : 400)
        return Theming.dockHeight
    }

    // --- Local State ---
    readonly property bool dockHovered: bottomEdgeZone.hovered || contentHoverZone.hovered || topBufferZone.hovered || dockPreview.hovered

    // --- Functions ---
    function toggleLauncher() {
        // Never toggle over edit mode or an active Polkit prompt: the launcher
        // focus grab would steal keystrokes from edit mode or auth input.
        if (MatusEditMode.presented || MatusPolkitService.isActive)
            return
        if (!isSpotlight)
            drawerMotion.latchMotion()
        MatusOverlays.requestOverlay("launcher")
    }

    function closeLauncher() {
        if (_activeLauncherLoader.item)
            _activeLauncherLoader.item.close()
    }

    // To toggle a launcher command view
    function toggleCommand(name) {
        if (MatusEditMode.presented || MatusPolkitService.isActive)
            return
        if (!isSpotlight)
            drawerMotion.latchMotion()
        MatusOverlays.requestOverlay("launcher", "toggleCommand", [name])
    }

    function _updateRevealMotion() {
        _revealDuration = isFloat ? (reveal ? MatusMotion.durationMedium4 : MatusMotion.durationMedium3) : (reveal ? MatusMotion.durationDefaultSpatial : MatusMotion.durationLong3)
        _revealCurve = isFloat ? (reveal ? MatusMotion.curveEmphasizedDecel : MatusMotion.curveEmphasizedAccel) : MatusMotion.curveDefaultSpatial
    }

    // --- Event Handlers & Connections ---
    onRevealChanged: {
        _updateRevealMotion()
        revealProgress = reveal ? 1 : 0
        if (MatusOverlays.shellReady)
            MatusSoundService.playPanel(reveal)
    }

    onIsBottomChanged: {
        if (MatusOverlays.shellReady) {
            orientationAnim.stop()
            root.orientationOffsetX = -Math.round(root.width > 0 ? root.width : 1920)
            orientationTimer.restart()
        }
    }

    onIsSpotlightChanged: {
        if (launcherLoader.item && launcherLoader.item.isOpen)
            launcherLoader.item.close()
        if (spotlightLoader.item && spotlightLoader.item.isOpen)
            spotlightLoader.item.close()
        if (root._ready)
            MatusOverlays.registerOverlay("launcher", root.isSpotlight ? spotlightLoader : launcherLoader, true)
    }

    onSpotlightActiveChanged: {
        if (spotlightActive) {
            spotlightScaleAnim.stop()
            spotlightCard.scale = 0.82
            spotlightScaleAnim.start()
        } else {
            spotlightScaleAnim.stop()
        }
    }

    Component.onCompleted: {
        _updateRevealMotion()
        revealProgress = reveal ? 1 : 0
        _ready = true
        MatusOverlays.drawersContent = root
        MatusOverlays.registerOverlay("launcher", root.isSpotlight ? spotlightLoader : launcherLoader, true)
    }

    anchors.fill: parent
    z: 3

    // Full-screen click catcher, active only while the launcher is open.
    MouseArea {
        id: outsideClickCatcher

        anchors.fill: parent
        visible: root.launcherActive
        onClicked: root.closeLauncher()
    }

    Timer {
        id: orientationTimer

        interval: MatusMotion.durationShort2
        onTriggered: orientationAnim.restart()
    }

    NumberAnimation {
        id: orientationAnim

        target: root
        property: "orientationOffsetX"
        from: -Math.round(root.width > 0 ? root.width : 1920)
        to: 0
        duration: MatusMotion.durationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultSpatial
    }

    // Input focus grabber: routes compositor keyboard focus to the launcher on open
    HyprlandFocusGrab {
        active: root.launcherActive
        windows: root.shellPanel ? [root.shellPanel] : []
        onCleared: {
            if (root.launcherActive)
                root.closeLauncher()
        }
    }

    // Screen-edge reveal trigger strip, sized to the frame-ring zone only.
    Item {
        id: bottomEdgeArea

        visible: root.dockHoverZoneActive
        z: 9999
        y: !root.dockAtTop ? (parent.height - height) : 0
        x: (parent.width - width) / 2 + root.orientationOffsetX
        width: root.panelWidth
        height: root.reveal ? root.frameInset : (root.frameInset + 6)

        HoverHandler {
            id: bottomEdgeZone
        }
    }

    // Open-motion state (Morph or Slide, latched at open).
    DrawerMotion {
        id: drawerMotion

        dockEnabled: MatusConfig.dock.enabled
        launcherActive: root.morphLauncherActive
        revealProgress: root.revealProgress
        launcherItem: launcherLoader.item
    }

    // Clipped drawer viewport — hosts dock + launcher. The clip rect is the animated
    // background silhouette: content squeezed/overflowing during height morphs (the
    // launcher's bottom-anchored stack) is cut at the card edge in both modes. The
    // clipping curtain (height*progress + clip, content sliding inside) reveals
    // dock and launcher slide sessions; the float dock reveal instead slides the
    // whole clipped viewport rigidly off the screen edge (BarPopout contentClip pattern).
    Item {
        id: drawerViewport

        width: root.panelWidth
        height: drawerContent.height + (root.isFloat ? 0 : root.overshootBuffer + root.dotOverhangBuffer)
        // Offsets baked into x/y, NOT transform: Translate — Quickshell's mask
        // Region only tracks item x/y/w/h (orientation flip on x, float reveal
        // on y; dock content hitbox staleness).
        y: (!root.dockAtTop ? (parent.height - height - (root.frameInset - root.dotOverhangBuffer)) : (root.frameInset - root.dotOverhangBuffer)) + (root.isFloat ? root.floatTranslateY : 0)
        x: (parent.width - width) / 2 + root.orientationOffsetX
        clip: true // always clip so content doesnt overflow the bg morph changes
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

            // Keep the viewport itself transform-free; ShellMask tracks its geometry.
            transform: Matrix4x4 {
                matrix: BlobJelly.deform(root.deforms, "drawer")
            }

            x: 0
            y: {
                // The clamp hands overshoot expression to the blob deform; at 0%
                // deform scale no jelly can express it, so keep the raw spatial overshoot.
                const progress = MatusConfig.animation.jellyStrength > 0 ? Math.max(0, Math.min(1, root.revealProgress)) : root.revealProgress
                return root.isFloat ? 0 : (root.dockAtTop ? (root.dotOverhangBuffer - (drawerContent.height + root.dotOverhangBuffer) * (1 - progress)) : (root.overshootBuffer + (drawerContent.height + root.dotOverhangBuffer) * (1 - progress)))
            }
            width: parent.width
            height: root.panelHeight

            Dock {
                id: dockInstance

                anchors.fill: parent
                panelScreen: root.screen
                hovered: root.dockHovered
                previewCardHovered: dockPreview.hovered
                opacity: (root.morphLauncherActive || drawerMotion.isSlide || (!dockInstance.isActive && root.revealProgress <= 0)) ? 0 : 1
                visible: opacity > 0.01

                onLauncherRequested: root.toggleLauncher()

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            Loader {
                id: launcherLoader

                active: false
                asynchronous: true
                anchors.fill: parent
                opacity: (root.morphLauncherActive || (drawerMotion.isSlide && root.revealProgress > 0)) ? 1 : 0
                visible: opacity > 0.01
                focus: true
                sourceComponent: Launcher {}
                onLoaded: MatusOverlays.notifyLoaded("launcher")

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Slide motions skip size animations (off-screen snaps + frozen
            // exit); size animates in Morph sessions and in-launcher switches.
            Behavior on height {
                enabled: !drawerMotion.isSlide || root.revealProgress >= 1

                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }
        }

        // See Behavior on height above.
        Behavior on width {
            enabled: !drawerMotion.isSlide || root.revealProgress >= 1

            MatusAnim {
                type: MatusAnim.SlowEffects
            }
        }
    }

    // Centered Spotlight launcher card — scales from center on open, fades on close.
    Item {
        id: spotlightCard

        readonly property bool _expanded: spotlightLoader.item ? spotlightLoader.item.hasContent : false

        width: {
            const desired = spotlightLoader.item ? spotlightLoader.item.implicitWidth : Theming.dockPanelWidth
            const maxW = root.screen ? root.screen.width - 2 * (root.frameInset + Theming.spacingXl) : desired
            return maxW > 0 ? Math.min(desired, maxW) : desired
        }
        height: {
            const desired = spotlightLoader.item ? spotlightLoader.item.implicitHeight : 0
            const maxH = root.screen ? root.screen.height - 2 * (root.frameInset + Theming.spacingXl) : desired
            return maxH > 0 ? Math.min(desired, maxH) : desired
        }
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        transformOrigin: Item.Center
        opacity: root.spotlightActive ? 1 : 0
        visible: opacity > 0.01
        focus: root.spotlightActive

        // Floating card background + analytical shadow (unclipped so shadow isn't cut)
        Rectangle {
            anchors.fill: parent
            radius: spotlightCard._expanded ? Theming.radiusLg : (height / 2)
            color: Theming.shellSurface

            Behavior on radius {
                enabled: root.spotlightActive && spotlightCard.opacity > 0.01

                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            MatusShellShadow {
                active: spotlightCard.opacity > 0.01
            }
        }

        // Absorb clicks inside the card so they don't fall through to outsideClickCatcher
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: function (event) {
                if (spotlightLoader.item)
                    spotlightLoader.item.forceSearchFocus()
                event.accepted = true
            }
        }

        // Clipped content host for the Spotlight Launcher
        Item {
            anchors.fill: parent
            clip: true

            Loader {
                id: spotlightLoader

                active: false
                asynchronous: true
                anchors.fill: parent
                focus: true
                sourceComponent: Launcher {
                    spotlightMode: true
                }
                onLoaded: MatusOverlays.notifyLoaded("launcher")
            }
        }

        NumberAnimation {
            id: spotlightScaleAnim

            target: spotlightCard
            property: "scale"
            to: 1.0
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on width {
            enabled: root.spotlightActive && !spotlightScaleAnim.running

            MatusAnim {
                type: MatusAnim.SlowEffects
            }
        }

        Behavior on height {
            enabled: root.spotlightActive && spotlightCard.opacity > 0.01

            MatusAnim {
                type: MatusAnim.DefaultSpatial
            }
        }
    }

    // Anti-close buffer — prevents accidental close on cursor drift.
    Item {
        id: topBufferArea

        visible: root.dockHoverZoneActive && root.reveal
        z: 9999
        y: !root.dockAtTop ? (drawerViewport.y - height) : (drawerViewport.y + drawerViewport.height)
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.panelWidth
        height: Math.round(Theming.dockHeight / 2)

        HoverHandler {
            id: topBufferZone
        }
    }

    // Dock hover preview content, a detached card floating above/below the dock
    DockPreview {
        id: dockPreview

        z: 10001
        dockAtTop: root.dockAtTop

        // Lifts the card off the dock edge by one spacing
        y: root.dockAtTop ? drawerViewport.y + drawerContent.y + drawerContent.height + Theming.spacing : drawerViewport.y + drawerContent.y - height - Theming.spacing
        x: {
            const desired = drawerViewport.x + dockInstance.previewAnchorX - width / 2
            const margin = Theming.spacing
            const minX = screen ? screen.x + margin : margin
            const maxX = screen ? screen.x + screen.width - width - margin : drawerViewport.width - width - margin
            return Math.max(minX, Math.min(desired, Math.max(minX, maxX)))
        }
        app: root.reveal && !MatusEditMode.presented ? dockInstance.previewApp : null
        // Width cap: largest whole-card count (capped at 3) that fits the screen width so
        // the card is never wider than the bounds, and a fitting row centers exactly.
        maxWidth: {
            const m = Theming.spacingXl * 2
            const availableWidth = screen ? screen.width : drawerViewport.width
            const room = availableWidth - 2 * m
            const p = dockPreview.cardPadding
            const t = dockPreview.thumbWidth
            const n = Math.max(1, Math.min(3, Math.floor((room - p) / (t + p))))
            return n * t + (n + 1) * p
        }
    }

    Connections {
        function onToggleLauncher() {
            root.toggleLauncher()
        }

        target: MatusOverlays
    }

    Connections {
        function onSleepRequested() {
            root.closeLauncher()
        }

        function onLockRequested() {
            root.closeLauncher()
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff)
                root.closeLauncher()
        }

        target: MatusIdleService
    }

    // only animate reveal after shell ready
    Behavior on revealProgress {
        enabled: root._ready && MatusOverlays.shellReady

        // Float mode matches Sidebar float's emphasized motion tokens.
        NumberAnimation {
            id: revealAnimation

            duration: root._revealDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._revealCurve
        }
    }
}
