import "../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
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
    readonly property alias dockPreviewHitbox: dockPreview
    readonly property alias dockWidget: dockInstance
    readonly property alias isSlide: drawerMotion.isSlide

    // Mask items consumed by ShellMask: null while inactive, so the
    // active-time predicates live here beside the reveal state they read.
    readonly property Item launcherMaskItem: launcherActive ? outsideClickCatcher : null
    readonly property Item dockEdgeMaskItem: dockHoverZoneActive ? bottomEdgeArea : null
    readonly property Item dockContentMaskItem: reveal ? drawerViewport : null
    readonly property Item dockBufferMaskItem: dockHoverZoneActive && reveal ? topBufferArea : null
    readonly property Item dockPreviewMaskItem: previewBgVisible ? dockPreview : null

    // --- Preview Contract (consumed by DockPreviewBackground + ShellMask) ---
    // DrawersContent fills the window, so these coordinates are window
    // coordinates
    readonly property bool previewBgVisible: dockPreview.shown
    readonly property real previewBgX: dockPreview.x
    readonly property real previewBgY: dockPreview.y
    readonly property real previewBgWidth: dockPreview.width
    readonly property real previewBgHeight: dockPreview.height

    // --- Keyboard & Space Reservation ---
    property bool needsKeyboardFocus: launcherActive
    // Float mode reserves frameInset (margin + frame-ring thickness), not just the margin, so
    // tiled windows never overlap the lifted dock's top strip in bar-connected x dock-float.
    readonly property int dockReservationZone: launcherActive ? -1 : (dockInstance.exclusiveZoneHeight > 0 ? dockInstance.exclusiveZoneHeight + root.frameInset : -1)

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
    readonly property bool launcherActive: launcherLoader.item && launcherLoader.item.isOpen
    readonly property bool showDock: !launcherActive && dockInstance.isActive
    readonly property bool dockHoverZoneActive: MatusConfig.dock.enabled && (!MatusConfig.dock.pinned || dockInstance.visHideDock)
    readonly property real roundedCornerRadius: MatusConfig.dock.roundCornerRadius

    // Instant reveal target — DrawerBackground binds to the animated
    // revealProgress below, so content and background share one clock.
    readonly property bool reveal: !MatusLockService.locked && !MatusLockService.lockPending && (launcherActive || showDock)
    property real revealProgress: 0
    // Keep reveal deformation through spatial overshoot, which can cross 1 before settling.
    readonly property bool revealAnimating: revealAnimation.running
    property real orientationOffsetX: 0
    // Panel size: dock width/height at rest, launcher view size while open
    // or sliding out (clamped to the screen for wide views).
    readonly property int panelWidth: {
        if (!launcherActive && !drawerMotion.isSlide)
            return dockInstance.desiredWidth
        if (!launcherActive && drawerMotion.slideWidth > 0) {
            const maxSlideW = screen ? screen.width - 2 * (frameInset + Theming.spacingXl) : 0
            return maxSlideW > 0 ? Math.min(drawerMotion.slideWidth, maxSlideW) : drawerMotion.slideWidth
        }
        const desired = launcherLoader.item ? launcherLoader.item.implicitWidth : Theming.dockPanelWidth
        const maxW = screen ? screen.width - 2 * (frameInset + Theming.spacingXl) : 0
        return maxW > 0 ? Math.min(desired, maxW) : desired
    }
    readonly property int panelHeight: {
        if (launcherActive)
            return launcherLoader.item ? launcherLoader.item.implicitHeight : 400
        if (drawerMotion.isSlide)
            return drawerMotion.slideHeight > 0 ? drawerMotion.slideHeight : (launcherLoader.item ? launcherLoader.item.implicitHeight : 400)
        return Theming.dockHeight
    }

    // --- Local State ---
    readonly property bool dockHovered: bottomEdgeZone.hovered || contentHoverZone.hovered || topBufferZone.hovered || dockPreview.hovered

    // --- Functions ---
    function toggleLauncher() {
        // Never toggle over an active Polkit prompt: the launcher focus grab
        // would steal keystrokes from the auth input.
        if (MatusPolkitService.isActive)
            return
        drawerMotion.latchMotion()
        MatusOverlays.requestOverlay("launcher")
    }

    function closeLauncher() {
        if (launcherLoader.item)
            launcherLoader.item.close()
    }

    // To toggle a launcher command view
    function toggleCommand(name) {
        if (MatusPolkitService.isActive)
            return
        drawerMotion.latchMotion()
        MatusOverlays.requestOverlay("launcher", "toggleCommand", [name])
    }

    // --- Event Handlers & Connections ---
    onRevealChanged: {
        revealProgress = reveal ? 1 : 0
    }

    onIsBottomChanged: {
        if (MatusOverlays.shellReady) {
            orientationAnim.stop()
            root.orientationOffsetX = -Math.round(root.width > 0 ? root.width : 1920)
            orientationTimer.restart()
        }
    }

    Component.onCompleted: {
        MatusOverlays.drawersContent = root
        MatusOverlays.registerOverlay("launcher", launcherLoader, true)
    }

    anchors.fill: parent
    z: 3

    // Full-screen click catcher, active only while the launcher is open.
    MouseArea {
        id: outsideClickCatcher

        anchors.fill: parent
        visible: root.launcherActive
        onClicked: {
            if (launcherLoader.item)
                launcherLoader.item.close()
        }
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
            if (root.launcherActive && launcherLoader.item)
                launcherLoader.item.close()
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
        launcherActive: root.launcherActive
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
                opacity: (root.launcherActive || !dockInstance.isActive) ? 0 : 1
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
                opacity: root.launcherActive ? 1 : 0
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

    // Dock hover preview content, appear above/below the dock and looks like connected popout
    DockPreview {
        id: dockPreview

        z: 10001
        deforms: root.deforms

        // Float preview mode lifts the card off the dock edge by one spacing
        y: {
            const gap = MatusConfig.dock.previewMode === "float" ? Theming.spacing : 0
            if (root.dockAtTop) {
                return drawerViewport.y + drawerContent.y + drawerContent.height + gap
            }
            return drawerViewport.y + drawerContent.y - height - gap
        }
        x: {
            const isFloatPreview = MatusConfig.dock.previewMode === "float"
            const desired = drawerViewport.x + dockInstance.previewAnchorX - width / 2
            if (isFloatPreview) {
                const margin = Theming.spacing
                const minX = screen ? screen.x + margin : margin
                const maxX = screen ? screen.x + screen.width - width - margin : drawerViewport.width - width - margin
                return Math.max(minX, Math.min(desired, Math.max(minX, maxX)))
            }
            const margin = Math.max(Theming.radiusLg, MatusConfig.dock.floatRadius) + root.roundedCornerRadius + Theming.spacingSm
            const minX = drawerViewport.x + margin
            const maxX = drawerViewport.x + drawerViewport.width - width - margin
            return Math.max(minX, Math.min(desired, Math.max(minX, maxX)))
        }
        app: root.reveal ? dockInstance.previewApp : null
        // Width cap: largest whole-card count (capped at 3) that fits the dock width (or screen width in float preview) so
        // the card is never wider than the bounds, and a fitting row centers exactly.
        maxWidth: {
            const isFloatPreview = MatusConfig.dock.previewMode === "float"
            const m = isFloatPreview ? (Theming.spacingXl * 2) : (Math.max(Theming.radiusLg, MatusConfig.dock.floatRadius) + root.roundedCornerRadius + Theming.spacingSm)
            const availableWidth = isFloatPreview ? (screen ? screen.width : drawerViewport.width) : drawerViewport.width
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
        enabled: MatusOverlays.shellReady

        MatusAnim {
            id: revealAnimation

            type: MatusAnim.DefaultSpatial
        }
    }
}
