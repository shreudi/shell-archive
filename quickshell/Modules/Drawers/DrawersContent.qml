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

    // --- Hitbox Aliases (consumed by ShellMask) ---
    readonly property alias launcherHitbox: outsideClickCatcher
    readonly property alias dockEdgeHitbox: bottomEdgeArea
    readonly property alias dockContentHitbox: drawerViewport
    readonly property alias dockBufferHitbox: topBufferArea
    readonly property alias dockPreviewHitbox: dockPreview
    readonly property alias dockWidget: dockInstance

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
    // Launcher-only motion (Caelestia Wrapper pattern): when the dock is absent
    // or hidden at open time the launcher keeps its frozen size instead of
    // morphing into a dock strip — connected reveals with the clipping
    // curtain the dock background uses (height*progress + clip, content
    // sliding inside), float slides rigidly like the dock capsule. Latched
    // at open so hover changes can't flip the motion mid-session; cleared
    // once revealProgress settles to 0, after which the size snaps back to
    // dock size while off-screen.
    property bool launcherSlide: false
    property int frozenWidth: 0
    property int frozenHeight: 0
    // A slide latch only counts while the launcher is open, or while the
    // drawer is hidden and sliding out. A dock hover-reveal that interrupts
    // a slide-close takes the dock size/motion back immediately.
    readonly property bool slideSession: launcherSlide && (launcherActive || !reveal)
    // Float capsule has detached round corners, so it always slides as a
    // rigid piece; connected fused chrome always uses the clipping curtain.
    readonly property bool useRigidSlide: isFloat
    readonly property bool useCurtain: !useRigidSlide
    // Rigid slide reveal: whole clipped viewport translates off/on the edge.
    // Float capsule always uses this; connected chrome uses the curtain
    // below (mirrors bar float revealTranslateY).
    // Consumes the animated drawerContent.height (not instant targetHeight) so content and the
    // background capsule — which translates by the identically-animated drawerHeight — stay glued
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
    property real orientationOffsetX: 0
    // Launcher views may declare implicitWidth (wallpaper carousel); clamp to
    // the screen so wide views can't overflow the monitor.
    readonly property int targetWidth: {
        // never retargeting to dock size (or the debounced filter height)
        // mid-exit.
        if (!launcherActive && !slideSession)
            return dockInstance.desiredWidth
        if (!launcherActive && slideSession && frozenWidth > 0)
            return frozenWidth
        const desired = launcherLoader.item ? launcherLoader.item.implicitWidth : Theming.dockPanelWidth
        const maxW = screen ? screen.width - 2 * (frameInset + Theming.spacingXl) : 0
        return maxW > 0 ? Math.min(desired, maxW) : desired
    }
    readonly property int targetHeight: {
        if (launcherActive)
            return launcherLoader.item ? launcherLoader.item.implicitHeight : 400
        if (slideSession)
            return frozenHeight > 0 ? frozenHeight : (launcherLoader.item ? launcherLoader.item.implicitHeight : 400)
        return Theming.dockHeight
    }

    // --- Local State ---
    readonly property bool dockHovered: bottomEdgeZone.hovered || contentHoverZone.hovered || topBufferZone.hovered || dockPreview.hovered

    // --- Functions ---
    // Latch the launcher motion mode before the open is requested, so size
    // Behaviors are already disabled when targetWidth flips from dock
    // desiredWidth to the launcher view width (no wide-dock shrink-in).
    // Motion follows config dock presence (enabled), never transient hover.
    // The onLauncherActiveChanged handler below remains as a fallback.
    function latchSlide() {
        if (!launcherActive) {
            launcherSlide = !MatusConfig.dock.enabled
            frozenWidth = 0
            frozenHeight = 0
        }
    }

    function toggleLauncher() {
        // Never toggle over an active Polkit prompt: the launcher focus grab
        // would steal keystrokes from the auth input.
        if (MatusPolkitService.isActive)
            return
        latchSlide()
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
        latchSlide()
        MatusOverlays.requestOverlay("launcher", "toggleCommand", [name])
    }

    // --- Event Handlers & Connections ---
    onRevealChanged: {
        revealProgress = reveal ? 1 : 0
    }

    // Latch the launcher motion mode at open time, release once the close
    // animation settles so later dock reveals follow the configured mode.
    onLauncherActiveChanged: {
        if (launcherActive) {
            launcherSlide = !MatusConfig.dock.enabled
            frozenWidth = 0
            frozenHeight = 0
        } else if (slideSession && launcherLoader.item) {
            const maxW = screen ? screen.width - 2 * (frameInset + Theming.spacingXl) : 0
            const desired = launcherLoader.item.implicitWidth
            frozenWidth = maxW > 0 ? Math.min(desired, maxW) : desired
            frozenHeight = launcherLoader.item.implicitHeight
        }
    }

    onRevealProgressChanged: {
        if (revealProgress === 0)
            launcherSlide = false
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
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.targetWidth
        height: root.reveal ? root.frameInset : (root.frameInset + 6)

        transform: Translate {
            x: root.orientationOffsetX
        }

        HoverHandler {
            id: bottomEdgeZone
        }
    }

    // Clipped drawer viewport — hosts dock + launcher. The clip rect is the animated
    // background silhouette: content squeezed/overflowing during height morphs (the
    // launcher's bottom-anchored stack) is cut at the card edge in both modes. The
    // clipping curtain (height*progress + clip, content sliding inside) reveals
    // dock and launcher slide sessions; the float dock reveal instead slides the
    // whole clipped viewport rigidly off the screen edge (BarPopout contentClip pattern).
    Item {
        id: drawerViewport

        width: root.targetWidth
        height: drawerContent.height + (root.useCurtain ? root.overshootBuffer + root.dotOverhangBuffer : 0)
        y: !root.dockAtTop ? (parent.height - height - (root.frameInset - root.dotOverhangBuffer)) : (root.frameInset - root.dotOverhangBuffer)
        anchors.horizontalCenter: parent.horizontalCenter
        clip: true // always clip so content doesnt overflow the bg morph changes
        focus: true

        transform: Translate {
            x: root.orientationOffsetX
            y: root.useRigidSlide ? root.floatTranslateY : 0
        }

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
            y: root.useRigidSlide ? 0 : (root.dockAtTop ? (root.dotOverhangBuffer - (drawerContent.height + root.dotOverhangBuffer) * (1 - root.revealProgress)) : (root.overshootBuffer + (drawerContent.height + root.dotOverhangBuffer) * (1 - root.revealProgress)))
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

            // Slide sessions skip size animations (off-screen snaps + frozen
            // exit); size animates in morph sessions and in-launcher view switches.
            Behavior on height {
                enabled: !root.launcherSlide || root.revealProgress >= 1

                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }
        }

        // See Behavior on height above.
        Behavior on width {
            enabled: !root.launcherSlide || root.revealProgress >= 1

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
        width: root.targetWidth
        height: Math.round(Theming.dockHeight / 2)

        HoverHandler {
            id: topBufferZone
        }
    }

    // Dock hover preview content, appear above/below the dock and looks like connected popout
    DockPreview {
        id: dockPreview

        z: 10001
        // Float preview mode lifts the card off the dock edge by one spacing
        y: {
            const gap = MatusConfig.dock.previewMode === "float" ? Theming.spacing : 0
            if (root.dockAtTop) {
                return drawerViewport.y + drawerContent.y + (root.isFloat ? root.floatTranslateY : 0) + drawerContent.height + gap
            }
            return drawerViewport.y + drawerContent.y + (root.isFloat ? root.floatTranslateY : 0) - height - gap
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
            type: MatusAnim.SlowEffects
        }
    }
}
