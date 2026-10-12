pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper renderer on the bottommost Wayland layer.
// Each wallpaper change layers a fresh layer on top that fades in once ready
// (caelestia-style create-on-top), hosted on an oversized plane that pans with
// workspaces/panels for parallax. Statics render as Image; applied animated
// wallpapers (video/GIF) render live via AnimatedWallpaperLayer, while
// animated previews use the daemon's extracted static frame instead.
// Recolor is triggered separately by MatusWallpaperService.applyWallpaper.
Variants {
    id: root

    // Forces the wallpaper service singleton to instantiate at boot so its startup
    // matugen + current-wallpaper symlink hooks fire (singleton loads on first reference).
    property string wpServiceAnchor: MatusWallpaperService.currentPath

    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData

        // --- Monitor & Screen State ---
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)

        // --- Local State ---

        // Empty until config loads so the bundled default isn't shown when a saved
        // path exists (avoids default→saved wallpaper flash at boot).
        // Live carousel preview (MatusWallpaperService.previewPath) overrides the
        // applied wallpaper; clearing it crossfades back with no matugen run.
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
        // Newest wallpaper layer. Older layers self-destruct once a newer one is
        // Ready — a fresh Image per change means its Ready can never be mistaken
        // for a previous source's (the race the old dual-layer swap had).
        property var currentLayer: null
        property var appliedLayer: null
        readonly property bool previewActive: MatusWallpaperService.previewPath.length > 0

        // --- Parallax State ---

        // workspace parallax: oversized container panned across the
        // overscan slack, each workspace maps to a fixed offset along the image.
        readonly property bool parallaxActive: MatusConfig.wallpaper.parallaxEnabled && MatusConfig.wallpaper.parallaxZoom > 1.0
        readonly property real parallaxZoom: parallaxActive ? MatusConfig.wallpaper.parallaxZoom : 1.0
        readonly property int parallaxChunkSize: 10
        readonly property real parallaxOpenNudge: 1 / (parallaxChunkSize - 1) / 2

        // Per-screen active workspace; special/negative ids clamp to position 0.
        readonly property int parallaxWsId: Math.max(1, Hyprland.monitorFor(modelData)?.activeWorkspace?.id ?? 1)
        readonly property real parallaxWorkspaceFraction: ((parallaxWsId - 1) % parallaxChunkSize) / (parallaxChunkSize - 1)

        // MatusOverlays is global, but popouts and the launcher exist only on the
        // bar screen — other screens' wallpapers must ignore the nudge entirely.
        readonly property bool parallaxIsBarScreen: MatusOverlays.barContent?.screen === modelData

        // Panel parallax (parallaxPanel config): 1D axis separation —
        // - Side popouts pan horizontally (X) proportional to their on-screen slot.
        // - Middle panels (DynamicIsland, Dashboard) pan vertically (Y) from the bar edge.
        // - Launcher drawer pans vertically (Y) from the bottom edge.
        // isOpen (not the registry slot, which survives until finishSlide()) means
        // the settle runs while the panel slides away.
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

        // Launcher zoom (optional) when the launcher drawer is opened.
        // Applied as a Scale transform, not width/height — animating size would
        // re-derive x/y every frame and make the pan Behaviors chase the zoom.
        readonly property real parallaxLauncherZoom: (parallaxActive && MatusConfig.wallpaper.launcherZoom && parallaxLauncherActive) ? MatusConfig.wallpaper.launcherZoomAmount : 1.0

        // Latched pan fractions: seeded by a binding, then written ONLY by the
        // recompute handlers below so the settle decision always precedes the pan.
        property real parallaxFractionX: clamp01(parallaxWorkspaceFraction + parallaxNudgeX)
        property real parallaxFractionY: clamp01(0.5 + parallaxNudgeY)

        // Nudge-magnitude decrease means release (slow settle); increase/equal or
        // workspace switch keeps the regular pan. Per-axis flags are mandatory —
        // X and Y can change in the same turn (side popout swapped for a middle
        // one) and a shared flag would mis-time the other axis.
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

        // Layer the current wallpaper on a fresh layer; it fades in on top once
        // ready, and superseded layers self-destruct.
        function showCurrent() {
            if (currentPath === "" || currentPath === undefined)
                return;
            // Carousel previews always fade — zoom transitions on every scroll
            // step are nauseating; the user's configured transition only applies
            // to real wallpaper changes.
            const previewing = bgRoot.previewActive;
            const animated = MatusWallpaperService.isAnimated(currentPath);
            // Live target: applied animated wallpapers play, statics and animated
            // PREVIEWS render still images. Static mode degrades animated
            // sources to their extracted frame (zero decode cost). On apply of
            // the previewed wallpaper the path is unchanged, so the isLive
            // mismatch is what forces the static-preview layer to upgrade to
            // the live player here.
            const liveTarget = animated && !previewing && MatusWallpaperService.liveAllowed();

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

            // Confirmed wallpaper change (or initial boot):
            // Destroy any previous applied layer that was held underneath during preview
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
            // Upgrading a still layer that already displays this wallpaper's
            // extracted frame (preview apply / preview stop): the poster is
            // pixel-identical to what's beneath, so skip the entrance.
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

        // Still layers swap immediately; animated previews fade (mode forced by
        // the caller — zoom on every carousel step is nauseating).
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

        // Recompute-and-latch handlers: classify first (nudge release -> slow
        // settle, anything else -> regular pan), then move the latched fraction.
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
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "matushell:wallpaper"
        color: "black"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        Component.onCompleted: {
            showCurrent();
            // Seed the release classifiers: a window spawned mid-popout (hotplug)
            // must not misclassify its first close as a non-settle.
            parallaxPrevNudgeX = parallaxNudgeX;
            parallaxPrevNudgeY = parallaxNudgeY;
        }

        onCurrentPathChanged: showCurrent()

        // Apply of the previewed wallpaper keeps currentPath unchanged — the
        // previewPath flip is what re-runs showCurrent to upgrade the static
        // preview layer to the live player.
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

            target: MatusConfig.wallpaper
        }

        // Delay swap from still to live for more seemless transition
        Timer {
            id: liveSwapTimer

            interval: 350
            onTriggered: createLiveLayer()
        }

        // Fallback behind the wallpaper (loading, decode error, no image picked yet).
        Rectangle {
            id: baseColor

            anchors.fill: parent
            color: Theming.surface
            z: -1
        }

        // Wallpaper layers on an oversized, pannable plane: x/y pans across the
        // overscan slack while entrance fades compose on the images inside. Curves must
        // be non-overshoot (overshoot reveals wallpaper edges), and Behaviors only
        // run while parallax is active so toggling the feature snaps, not animates.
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

            // Created wallpaper layers stack here in creation order — the
            // newest paints on top while its entrance runs.
        }

        // Component wrapper so showCurrent() can instantiate the layer
        // dynamically. Lives inside bgRoot — a direct Variants child would be
        // re-templated per screen (with modelData injected) instead of hosted.
        Component {
            id: wallpaperLayerComp

            WallpaperLayer {}
        }

        Component {
            id: animatedLayerComp

            AnimatedWallpaperLayer {}
        }
    }

    // One fresh layer per wallpaper change: fades in on top once ready, with an
    // optional zoom entrance; superseded layers self-destruct shortly after the
    // newest one is ready (studied from caelestia's Wallpaper.qml — a fresh layer
    // per change means its ready can never be mistaken for an older source,
    // unlike swapping sources on shared layers). Statics decode from the file;
    // animated previews decode the daemon's extracted frame with a
    // frame → thumb → default fallback chain.
    component WallpaperLayer: Image {
        id: wpLayer

        // --- Public API ---
        required property var host
        required property url fallbackSource
        // Last link of the error chain (animated previews: thumb → default).
        required property url baseFallback
        // Zoom entrance start: 0.9 zoomIn / 1.1 zoomOut / 1.0 plain fade.
        required property real startScale

        // Unifies readiness with AnimatedWallpaperLayer for the host teardown timer.
        readonly property bool layerReady: status === Image.Ready

        // false for static
        readonly property bool isLive: false
        readonly property bool isCoveredByPreview: Boolean(host && host.appliedLayer === wpLayer && host.previewActive)

        function fadeOutAndDestroy() {
            enterAnim.stop();
            exitAnim.restart();
        }

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        // Async decode is mandatory — layers swap on every carousel step, and a
        // synchronous full-res decode stalls the whole QML thread.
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
                enterAnim.restart();
            else if (status === Image.Error && source !== fallbackSource)
                source = fallbackSource;
            else if (status === Image.Error && source !== baseFallback)
                source = baseFallback;
        }

        // Hardcoded entrance timings (500ms opacity OutCubic, 700ms zoom OutExpo)
        // — unique to the wallpaper crossfade, intentionally not tokenized.
        ParallelAnimation {
            id: enterAnim

            NumberAnimation {
                target: wpLayer
                property: "opacity"
                from: 0
                to: 1
                duration: 500
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: wpLayer
                property: "scale"
                from: wpLayer.startScale
                to: 1.0
                duration: 700
                easing.type: Easing.OutExpo
            }
        }

        NumberAnimation {
            id: exitAnim

            target: wpLayer
            property: "opacity"
            to: 0
            duration: 350
            easing.type: Easing.OutCubic
            onFinished: wpLayer.destroy()
        }

        // Superseded layer: linger only until the newest layer is ready, then
        // clear out after its entrance has visibly completed.
        Timer {
            running: !wpLayer.isCoveredByPreview && host.currentLayer !== null && host.currentLayer !== wpLayer && host.currentLayer.layerReady === true
            interval: 750
            onTriggered: wpLayer.destroy()
        }

        // Safety fallback: ensure superseded layers are destroyed even if the new layer stalls
        Timer {
            running: !wpLayer.isCoveredByPreview && host.currentLayer !== null && host.currentLayer !== wpLayer
            interval: 6000
            onTriggered: wpLayer.destroy()
        }
    }
}
