pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper renderer on the bottommost Wayland layer. Each change
// layers a fresh layer on top (caelestia-style create-on-top) on an oversized
// plane that pans with workspaces/panels for parallax. Recolor is triggered
// separately by MatusWallpaperService.applyWallpaper.
Variants {
    id: root

    // Anchors MatusWallpaperService at boot so startup matugen + symlink hooks fire.
    property string wpServiceAnchor: MatusWallpaperService.currentPath

    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData

        // --- Monitor & Screen State ---
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)

        // --- Local State ---

        // Empty until config loads (avoids default→saved flash); the carousel
        // preview overrides the applied wallpaper (crossfade back, no matugen run).
        property string currentPath: {
            if (!MatusConfig.configLoaded)
                return "";
            var p = MatusWallpaperService.previewPath.length > 0 ? MatusWallpaperService.previewPath : MatusConfig.wallpaper.path;
            if (p && p.length > 0)
                return "file://" + MatusWallpaperService.cleanPath(p);
            return defaultWallpaper;
        }
        readonly property url defaultWallpaper: Qt.resolvedUrl("../../../assets/wallpaper/matushell.png")
        readonly property var transitionModes: ["fade", "zoomIn", "zoomOut"]
        // Newest layer; older layers self-destruct once it is Ready.
        property var currentLayer: null
        property var appliedLayer: null
        readonly property bool previewActive: MatusWallpaperService.previewPath.length > 0
        readonly property bool isDelegatedLive: currentLayer !== null && currentLayer.isLive && !currentLayer.isGif && MatusWallpaperService.delegated(currentPath) && currentLayer.layerReady && !bgRoot.previewActive
        property bool delegatedSurfaceHidden: false

        // --- Parallax State ---

        // Workspace parallax: each workspace maps to a fixed offset along the oversized plane.
        readonly property bool parallaxActive: MatusConfig.wallpaper.parallaxEnabled && MatusConfig.wallpaper.parallaxZoom > 1.0
        readonly property real parallaxZoom: parallaxActive ? MatusConfig.wallpaper.parallaxZoom : 1.0
        readonly property int parallaxChunkSize: 10
        readonly property real parallaxOpenNudge: 1 / (parallaxChunkSize - 1) / 2

        // Per-screen active workspace; special/negative ids clamp to position 0.
        readonly property int parallaxWsId: Math.max(1, Hyprland.monitorFor(modelData)?.activeWorkspace?.id ?? 1)
        readonly property real parallaxWorkspaceFraction: ((parallaxWsId - 1) % parallaxChunkSize) / (parallaxChunkSize - 1)

        // Popouts/launcher nudge only exist on the bar screen.
        readonly property bool parallaxIsBarScreen: MatusOverlays.barContent?.screen === modelData

        // Panel parallax: side popouts pan X, middle panels and the launcher pan Y.
        // isOpen (not the registry slot) so the settle runs while the panel slides away.
        readonly property bool parallaxPanelEngaged: MatusConfig.wallpaper.parallaxPanel && parallaxIsBarScreen && MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.isOpen === true
        readonly property var parallaxPanelOverlay: parallaxPanelEngaged ? MatusOverlays.activeOverlay : null
        readonly property bool parallaxPanelIsMiddle: parallaxPanelOverlay ? (parallaxPanelOverlay.fixedMiddlePan === true) : false
        readonly property bool parallaxLauncherActive: parallaxIsBarScreen && MatusOverlays.drawersContent?.launcherActive === true

        readonly property real parallaxNudgeX: {
            if (!parallaxPanelOverlay || parallaxPanelIsMiddle)
                return 0;
            return clampSigned1((parallaxPanelOverlay.parallaxPanX / modelData.width - 0.5) * 2) * parallaxOpenNudge;
        }
        readonly property real parallaxNudgeY: {
            const launcher = parallaxLauncherActive ? -parallaxOpenNudge : 0;
            if (!parallaxPanelOverlay || !parallaxPanelIsMiddle)
                return launcher;
            // Y measures distance from the bar edge so top and bottom bars mirror.
            const barEdge = MatusOverlays.barContent?.isBottom === true ? 1 : 0;
            return (barEdge === 1 ? -parallaxOpenNudge : parallaxOpenNudge) + launcher;
        }

        // Launcher zoom as Scale transform — animating size would make the pan Behaviors chase it.
        readonly property real parallaxLauncherZoom: (parallaxActive && MatusConfig.wallpaper.launcherZoom && parallaxLauncherActive) ? MatusConfig.wallpaper.launcherZoomAmount : 1.0

        // Latched pan fractions, written only by the recompute handlers below.
        property real parallaxFractionX: clamp01(parallaxWorkspaceFraction + parallaxNudgeX)
        property real parallaxFractionY: clamp01(0.5 + parallaxNudgeY)

        // Nudge decrease = release (slow settle). Per-axis flags: X and Y can
        // change in the same turn; a shared flag would mis-time the other axis.
        property bool parallaxSettlingX: false
        property bool parallaxSettlingY: false
        property real parallaxPrevNudgeX: 0
        property real parallaxPrevNudgeY: 0
        readonly property int parallaxSettleDuration: Math.max(1, Math.round(900 * MatusConfig.animation.speedScale / 100))

        function clamp01(value) {
            return Math.max(0, Math.min(1, value));
        }

        function clampSigned1(value) {
            return Math.max(-1, Math.min(1, value));
        }

        function resolveTransitionMode() {
            const pref = MatusConfig.wallpaper.transition;
            if (pref === "fade")
                return "fade";
            if (pref === "zoom")
                return Math.random() < 0.5 ? "zoomIn" : "zoomOut";
            if (transitionModes.includes(pref))
                return pref;
            return transitionModes[Math.floor(Math.random() * transitionModes.length)];
        }

        function scaleForMode(mode) {
            return mode === "zoomIn" ? 0.9 : mode === "zoomOut" ? 1.1 : 1.0;
        }

        // Layer the current wallpaper on a fresh layer, fading in on top once ready.
        function showCurrent() {
            if (currentPath === "" || currentPath === undefined)
                return;
            // Carousel previews always fade — zoom transitions on every scroll
            // step are nauseating; the user's configured transition only applies
            // to real wallpaper changes.
            const previewing = bgRoot.previewActive;
            const animated = MatusWallpaperService.isAnimated(currentPath);
            // Animated wallpapers play live; statics and animated PREVIEWS render
            // stills (zero decode cost). On apply the path is unchanged — the
            // isLive mismatch is what upgrades the still preview to the live player.
            // GIFs play in-shell; delegated video additionally requires walld and
            // no parallax — under parallax video degrades to its poster still.
            const liveTarget = animated && !previewing && (MatusWallpaperService.isVideo(currentPath) ? MatusWallpaperService.delegated(currentPath) : MatusWallpaperService.liveAllowed());

            // 1. Previewing from carousel/picker:
            if (previewing) {
                // Latch the active applied layer underneath before stacking preview
                if (appliedLayer === null && currentLayer !== null)
                    appliedLayer = currentLayer;

                // If previewing the already applied wallpaper, revert to appliedLayer
                if (appliedLayer !== null && MatusWallpaperService.cleanPath(appliedLayer.source) === MatusWallpaperService.cleanPath(currentPath)) {
                    if (currentLayer !== appliedLayer) {
                        const prev = currentLayer;
                        currentLayer = appliedLayer;
                        if (prev !== null) {
                            if (prev.fadeOutAndDestroy)
                                prev.fadeOutAndDestroy();
                            else
                                prev.destroy();
                        }
                    }
                    liveSwapTimer.stop();
                    return;
                }

                liveSwapTimer.stop();
                createStillLayer(true);
                return;
            }

            // 2. Not previewing:
            // Returning from a cancelled preview back to the unchanged appliedLayer:
            if (appliedLayer !== null && currentLayer !== appliedLayer && MatusWallpaperService.cleanPath(appliedLayer.source) === MatusWallpaperService.cleanPath(currentPath)) {
                const prev = currentLayer;
                currentLayer = appliedLayer;
                liveSwapTimer.stop();
                if (prev !== null) {
                    if (prev.fadeOutAndDestroy)
                        prev.fadeOutAndDestroy();
                    else
                        prev.destroy();
                }
                return;
            }

            // Check if already on the desired target
            if (currentLayer && MatusWallpaperService.cleanPath(currentLayer.source) === MatusWallpaperService.cleanPath(currentPath) && currentLayer.isLive === liveTarget) {
                if (appliedLayer !== null && appliedLayer !== currentLayer) {
                    appliedLayer.destroy();
                    appliedLayer = currentLayer;
                }
                return;
            }

            // Confirmed change (or boot): destroy any applied layer held underneath during preview
            if (appliedLayer !== null && appliedLayer !== currentLayer) {
                appliedLayer.destroy();
                appliedLayer = null;
            }

            if (!liveTarget) {
                liveSwapTimer.stop();
                createStillLayer(false);
                return;
            }
            if (currentLayer === null) {
                liveSwapTimer.stop();
                createLiveLayer();
                return;
            }
            // The live swap itself is deferred so surface transitions on top
            // (launcher close + zoom settle, Hub window focus) finish before the
            // still → live handoff; the timer re-validates at fire time.
            liveSwapTimer.restart();
        }

        // Called only with liveTarget holding at fire time.
        function createLiveLayer() {
            if (MatusWallpaperService.previewPath.length > 0)
                return;
            // Upgrading a still layer showing this wallpaper's extracted frame: skip the entrance.
            const posterUrl = MatusWallpaperService.previewUrlFor(currentPath);
            const upgradingStill = currentLayer !== null && MatusWallpaperService.cleanPath(currentLayer.source) === MatusWallpaperService.cleanPath(posterUrl);
            currentLayer = animatedLayerComp.createObject(staticWallpaperContainer, {
                "host": bgRoot,
                "source": currentPath,
                "startScale": scaleForMode(resolveTransitionMode()),
                "skipEntrance": upgradingStill
            });
            if (!bgRoot.previewActive)
                appliedLayer = currentLayer;
        }

        // Still layers swap immediately; animated previews always fade — zoom per scroll step is nauseating.
        function createStillLayer(previewing) {
            const animated = MatusWallpaperService.isAnimated(currentPath);
            const sourceUrl = animated ? MatusWallpaperService.previewUrlFor(currentPath) : currentPath;
            if (animated)
                MatusWallpaperService.ensureThumb(currentPath);
            currentLayer = wallpaperLayerComp.createObject(staticWallpaperContainer, {
                "host": bgRoot,
                "source": sourceUrl,
                "fallbackSource": animated ? MatusWallpaperService.thumbUrl(currentPath) : defaultWallpaper,
                "baseFallback": defaultWallpaper,
                "startScale": scaleForMode(previewing ? "fade" : resolveTransitionMode())
            });
            if (!previewing)
                appliedLayer = currentLayer;
        }

        // Recompute-and-latch: classify settle vs regular pan, then move the fraction.
        onParallaxNudgeXChanged: {
            parallaxSettlingX = Math.abs(parallaxNudgeX) < Math.abs(parallaxPrevNudgeX);
            parallaxPrevNudgeX = parallaxNudgeX;
            parallaxFractionX = clamp01(parallaxWorkspaceFraction + parallaxNudgeX);
        }

        onParallaxNudgeYChanged: {
            parallaxSettlingY = Math.abs(parallaxNudgeY) < Math.abs(parallaxPrevNudgeY);
            parallaxPrevNudgeY = parallaxNudgeY;
            parallaxFractionY = clamp01(0.5 + parallaxNudgeY);
        }

        onParallaxWorkspaceFractionChanged: {
            parallaxSettlingX = false;
            parallaxFractionX = clamp01(parallaxWorkspaceFraction + parallaxNudgeX);
        }

        screen: modelData
        visible: !delegatedSurfaceHidden || !isDelegatedLive
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "matushell:wallpaper"
        mask: Region {}
        color: isDelegatedLive ? "transparent" : "black"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        Component.onCompleted: {
            showCurrent();
            // Seed release classifiers: a window spawned mid-popout (hotplug) must not misclassify its first close.
            parallaxPrevNudgeX = parallaxNudgeX;
            parallaxPrevNudgeY = parallaxNudgeY;
        }

        onCurrentPathChanged: showCurrent()

        onIsDelegatedLiveChanged: {
            if (isDelegatedLive) {
                hideSurfaceTimer.restart();
            } else {
                hideSurfaceTimer.stop();
                delegatedSurfaceHidden = false;
            }
        }

        // previewPath flip re-runs showCurrent, upgrading the static preview to live.
        Connections {
            function onPreviewPathChanged() {
                showCurrent();
            }

            target: MatusWallpaperService
        }

        Connections {
            function onAnimatedModeChanged() {
                showCurrent();
            }

            function onParallaxEnabledChanged() {
                // Swap the (possibly still-delegated) live layer for the matching
                // still/live layer — the isDelegatedLive binding alone would leave
                // the transparent video surface stranded over baseColor.
                showCurrent();
            }

            target: MatusConfig.wallpaper
        }

        // Delays the still → live swap so surface transitions on top settle first
        Timer {
            id: liveSwapTimer

            interval: 350
            onTriggered: createLiveLayer()
        }

        // Unmaps the bottom layer surface once poster crossfade over skwd finishes
        Timer {
            id: hideSurfaceTimer

            interval: 350
            onTriggered: {
                if (bgRoot.isDelegatedLive)
                    bgRoot.delegatedSurfaceHidden = true;
            }
        }

        // Fallback behind the wallpaper (loading, decode error, no image picked yet).
        Rectangle {
            id: baseColor

            anchors.fill: parent
            color: Theming.surface
            visible: !bgRoot.isDelegatedLive
            z: -1
        }

        // Oversized pannable plane; non-overshoot curves (overshoot reveals edges),
        // Behaviors gated on parallax so toggling snaps instead of animating.
        Item {
            id: staticWallpaperContainer

            width: parent.width * bgRoot.parallaxZoom
            height: parent.height * bgRoot.parallaxZoom
            scale: bgRoot.parallaxLauncherZoom
            x: -(width - parent.width) * bgRoot.parallaxFractionX
            y: -(height - parent.height) * bgRoot.parallaxFractionY
            z: 1

            Behavior on x {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: bgRoot.parallaxSettlingX ? bgRoot.parallaxSettleDuration : MatusMotion.durationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandardDecel
                }
            }

            Behavior on y {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: bgRoot.parallaxSettlingY ? bgRoot.parallaxSettleDuration : MatusMotion.durationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandardDecel
                }
            }

            Behavior on width {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: MatusMotion.durationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandardDecel
                }
            }

            Behavior on scale {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: MatusMotion.durationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandardDecel
                }
            }

            Behavior on height {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: MatusMotion.durationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandardDecel
                }
            }

            // Wallpaper layers stack here — newest paints on top while its entrance runs.
        }

        // createObject() wrapper — lives inside bgRoot so the Variants delegate
        // doesn't re-template it per screen (with modelData injected).
        Component {
            id: wallpaperLayerComp

            WallpaperLayer {}
        }

        Component {
            id: animatedLayerComp

            AnimatedWallpaperLayer {}
        }
    }

    // One fresh layer per change (caelestia-style create-on-top): a new layer's
    // Ready can never be mistaken for an older source's, unlike source swapping.
    component WallpaperLayer: Image {
        id: wpLayer

        // --- Public API ---
        required property var host
        required property url fallbackSource
        // Last link of the error chain (animated previews: thumb → default).
        required property url baseFallback
        // Zoom entrance start: 0.9 zoomIn / 1.1 zoomOut / 1.0 plain fade.
        required property real startScale

        // Matches AnimatedWallpaperLayer for the host teardown timer.
        readonly property bool layerReady: status === Image.Ready

        readonly property bool isLive: false

        function fadeOutAndDestroy() {
            lifecycle.fadeOutAndDestroy();
        }

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        // Async decode: layers swap on every carousel step; sync stalls the thread
        asynchronous: true
        // cache: true to share with lockscreen
        cache: true
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        opacity: 0
        Component.onDestruction: {
            source = "";
        }
        onStatusChanged: {
            if (status === Image.Ready)
                lifecycle.enter();
            else if (status === Image.Error && source !== fallbackSource)
                source = fallbackSource;
            else if (status === Image.Error && source !== baseFallback)
                source = baseFallback;
        }

        // Entrance/exit crossfade + superseded-layer retirement, shared with AnimatedWallpaperLayer
        WallpaperLayerLifecycle {
            id: lifecycle

            target: wpLayer
            host: wpLayer.host
        }
    }
}
