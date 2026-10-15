pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper fallback renderer on the bottommost Wayland layer.
// skwd-walld renders the applied wallpaper beneath this surface (which then
// unmaps); QML takes over only for parallax (stills only — animated sources
// degrade to their poster frame), carousel previews, and as the failure
// fallback so the desktop is never black over a dead walld. Each change layers
// a fresh layer on top (caelestia-style create-on-top) on an oversized plane
// that pans with workspaces/panels for parallax. Recolor is triggered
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
        // Walld owns the desktop while this holds: the surface stays hidden and
        // walld's renderer presents beneath. A pending apply keeps it hidden
        // through the swap; preview/parallax/failure re-maps the poster.
        readonly property bool walldRendering: MatusWallpaperService.walldRendering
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

        // The URL a still layer displays for this path: the file itself, or the
        // daemon-extracted poster frame for animated sources (video/GIF are
        // never decoded in-shell — walld renders them beneath the surface).
        function layerSourceFor(path) {
            const clean = MatusWallpaperService.cleanPath(path);
            return MatusWallpaperService.isAnimated(clean) ? MatusWallpaperService.previewUrlFor(clean) : path;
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

        // Entrance for a newly applied layer: Hub picker applies honor the
        // configured transition; launcher/IPC applies are instant (their
        // preview already showed the target — animating like-for-like pixels
        // is noise). "none" = skipEntrance.
        function resolveEntranceMode() {
            return MatusWallpaperService.applyUsesTransition ? resolveTransitionMode() : "none";
        }

        function scaleForMode(mode) {
            return mode === "zoomIn" ? 0.9 : mode === "zoomOut" ? 1.1 : 1.0;
        }

        // Layer the current wallpaper on a fresh layer, fading in on top once ready.
        // Animated sources layer their poster frame: walld presents the live
        // media beneath the hidden surface, or the poster IS the render while
        // previewing / falling back.
        function showCurrent() {
            if (currentPath === "" || currentPath === undefined)
                return;
            // Carousel previews always fade — zoom transitions on every scroll
            // step are nauseating; the user's configured transition only applies
            // to real wallpaper changes.
            const previewing = bgRoot.previewActive;
            const targetSource = layerSourceFor(currentPath);

            // 1. Previewing from carousel/picker:
            if (previewing) {
                // Latch the active applied layer underneath before stacking preview
                if (appliedLayer === null && currentLayer !== null)
                    appliedLayer = currentLayer;

                // If previewing the already applied wallpaper, revert to appliedLayer
                if (appliedLayer !== null && MatusWallpaperService.cleanPath(appliedLayer.source) === MatusWallpaperService.cleanPath(targetSource)) {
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
                    return;
                }

                createStillLayer(true);
                return;
            }

            // 2. Not previewing — returning from a cancelled preview back to the
            // unchanged appliedLayer:
            if (appliedLayer !== null && currentLayer !== appliedLayer && MatusWallpaperService.cleanPath(appliedLayer.source) === MatusWallpaperService.cleanPath(targetSource)) {
                const prev = currentLayer;
                currentLayer = appliedLayer;
                if (prev !== null) {
                    if (prev.fadeOutAndDestroy)
                        prev.fadeOutAndDestroy();
                    else
                        prev.destroy();
                }
                return;
            }

            // 3. Already layered with the target (re-runs while walld owns the
            // hidden surface): just consolidate the applied layer reference.
            if (currentLayer && MatusWallpaperService.cleanPath(currentLayer.source) === MatusWallpaperService.cleanPath(targetSource)) {
                if (appliedLayer !== null && appliedLayer !== currentLayer) {
                    appliedLayer.destroy();
                    appliedLayer = currentLayer;
                }
                return;
            }

            // 4. Confirmed change (or boot): retire any held applied layer and
            // stack the new one. While walld renders the delegated wall beneath
            // the hidden surface, this layer stands by as the failure fallback.
            if (appliedLayer !== null && appliedLayer !== currentLayer) {
                appliedLayer.destroy();
                appliedLayer = null;
            }
            createStillLayer(false, resolveEntranceMode());
        }

        // Still layers swap immediately; carousel previews always fade (hardcoded
        // — zoom per scroll step is nauseating). Applies resolve the entrance via
        // resolveEntranceMode: Hub applies use the configured transition,
        // launcher/IPC applies are instant.
        function createStillLayer(previewing, entranceMode) {
            const animated = MatusWallpaperService.isAnimated(currentPath);
            const sourceUrl = animated ? MatusWallpaperService.previewUrlFor(currentPath) : currentPath;
            if (animated)
                MatusWallpaperService.ensureThumb(currentPath);
            const mode = previewing ? "fade" : (entranceMode !== undefined ? entranceMode : resolveTransitionMode());
            currentLayer = wallpaperLayerComp.createObject(staticWallpaperContainer, {
                "host": bgRoot,
                "source": sourceUrl,
                "fallbackSource": animated ? MatusWallpaperService.thumbUrl(currentPath) : defaultWallpaper,
                "baseFallback": defaultWallpaper,
                "startScale": scaleForMode(mode),
                "skipEntrance": mode === "none"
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
        visible: !delegatedSurfaceHidden || !walldRendering
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "matushell:wallpaper"
        mask: Region {}
        color: walldRendering ? "transparent" : "black"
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

        onWalldRenderingChanged: {
            if (walldRendering) {
                hideSurfaceTimer.restart();
            } else {
                hideSurfaceTimer.stop();
                delegatedSurfaceHidden = false;
            }
        }

        // previewPath flip re-runs showCurrent; the service holds it through a
        // delegated apply so the surface unmaps straight onto fresh pixels.
        Connections {
            function onPreviewPathChanged() {
                showCurrent();
            }

            target: MatusWallpaperService
        }

        Connections {
            function onParallaxEnabledChanged() {
                // Swap the layer stack between the delegated still and the
                // parallax-rendered one; the walldRendering flip alone would
                // leave a stale layer beneath the transparent surface.
                showCurrent();
            }

            target: MatusConfig.wallpaper
        }

        Connections {
            // Late thumbnail extraction: re-poke the current layer if it fell
            // back off a not-yet-extracted poster frame (animated source).
            function onThumbReady(path) {
                if (currentLayer && MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(currentPath) && currentLayer.source !== MatusWallpaperService.previewUrlFor(currentPath))
                    currentLayer.retryPoster(MatusWallpaperService.previewUrlFor(currentPath));
            }

            target: MatusWallpaperService
        }

        // Unmaps the bottom layer surface once walld's renderer is confirmed
        // presenting beneath it
        Timer {
            id: hideSurfaceTimer

            interval: 350
            onTriggered: {
                if (bgRoot.walldRendering)
                    bgRoot.delegatedSurfaceHidden = true;
            }
        }

        // Fallback behind the wallpaper (loading, decode error, no image picked yet).
        Rectangle {
            id: baseColor

            anchors.fill: parent
            color: Theming.surface
            visible: !bgRoot.walldRendering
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
    }

    // One fresh layer per change (caelestia-style create-on-top): a new layer's
    // Ready can never be mistaken for an older source's, unlike source swapping.
    component WallpaperLayer: Image {
        id: wpLayer

        // --- Public API ---
        required property var host
        required property url fallbackSource
        // Last link of the error chain (animated posters: thumb → default).
        required property url baseFallback
        // Zoom entrance start: 0.9 zoomIn / 1.1 zoomOut / 1.0 plain fade.
        required property real startScale
        // Instant-swap layers skip the entrance entirely (opacity/scale stay 1).
        property bool skipEntrance: false

        // Gates the superseded-layer teardown timers.
        readonly property bool layerReady: status === Image.Ready

        function fadeOutAndDestroy() {
            lifecycle.fadeOutAndDestroy();
        }

        // Retry a poster frame after its late extraction lands (thumb_ready).
        function retryPoster(url) {
            if (source !== url)
                source = url;
        }

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        // Async decode: layers swap on every carousel step; sync stalls the thread
        asynchronous: true
        // cache: true to share with lockscreen
        cache: true
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        opacity: skipEntrance ? 1 : 0
        Component.onDestruction: {
            source = "";
        }
        onStatusChanged: {
            if (status === Image.Ready) {
                if (!skipEntrance)
                    lifecycle.enter();
            } else if (status === Image.Error && source !== fallbackSource)
                source = fallbackSource;
            else if (status === Image.Error && source !== baseFallback)
                source = baseFallback;
        }

        // Entrance/exit crossfade + superseded-layer retirement.
        WallpaperLayerLifecycle {
            id: lifecycle

            target: wpLayer
            host: wpLayer.host
        }
    }
}
