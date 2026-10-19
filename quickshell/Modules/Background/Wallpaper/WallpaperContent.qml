pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper fallback renderer on the bottommost Wayland layer.
// skwd-walld renders the applied wallpaper beneath this surface
Variants {
    id: root

    // Anchors MatusWallpaperService at boot so startup matugen + symlink runs
    property string wpServiceAnchor: MatusWallpaperService.currentPath

    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData

        // --- Local State ---

        // Empty until config loads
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
        property var currentLayer: null
        property var appliedLayer: null
        readonly property bool previewActive: MatusWallpaperService.previewPath.length > 0
        readonly property bool walldRendering: MatusWallpaperService.walldRendering
        property bool delegatedSurfaceHidden: false

        // --- Parallax State ---

        readonly property bool parallaxActive: MatusConfig.wallpaper.parallaxEnabled && MatusConfig.wallpaper.parallaxZoom > 1.0
        readonly property real parallaxZoom: parallaxActive ? MatusConfig.wallpaper.parallaxZoom : 1.0
        readonly property int parallaxChunkSize: 10
        readonly property real parallaxOpenNudge: 1 / (parallaxChunkSize - 1) / 2

        // Per-screen active workspace special/negative ids clamp to position 0.
        readonly property int parallaxWsId: Math.max(1, Hyprland.monitorFor(modelData)?.activeWorkspace?.id ?? 1)
        readonly property real parallaxWorkspaceFraction: ((parallaxWsId - 1) % parallaxChunkSize) / (parallaxChunkSize - 1)

        // Popouts/launcher nudge only exist on the bar screen
        readonly property bool parallaxIsBarScreen: MatusOverlays.barContent?.screen === modelData

        // Panel parallax side popouts pan X, middle panels and the launcher pan Y.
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
            const barEdge = MatusOverlays.barContent?.isBottom === true ? 1 : 0;
            return (barEdge === 1 ? -parallaxOpenNudge : parallaxOpenNudge) + launcher;
        }

        // Launcher zoom as Scale transform
        readonly property real parallaxLauncherZoom: (parallaxActive && MatusConfig.wallpaper.launcherZoom && parallaxLauncherActive) ? MatusConfig.wallpaper.launcherZoomAmount : 1.0

        // Latched pan fractions
        property real parallaxFractionX: clamp01(parallaxWorkspaceFraction + parallaxNudgeX)
        property real parallaxFractionY: clamp01(0.5 + parallaxNudgeY)

        // Nudge decrease = release (slow settle). Per-axis flags: X and Y can
        // change in the same turn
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

        // The URL for still preview or skwd renderer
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

        function resolvePreviewTransitionMode() {
            const pref = MatusConfig.wallpaper.previewTransition;
            if (pref === "none")
                return "none";
            if (pref === "fade")
                return "fade";
            if (pref === "zoomIn")
                return "zoomIn";
            if (pref === "zoomOut")
                return "zoomOut";
            if (pref === "zoom")
                return Math.random() < 0.5 ? "zoomIn" : "zoomOut";
            if (pref === "slide") {
                const dir = MatusWallpaperService.previewDirection;
                return dir < 0 ? "slideLeft" : "slideRight";
            }
            if (pref === "slideLeft" || pref === "slideRight")
                return pref;
            if (pref === "random") {
                const choices = ["fade", "zoomIn", "zoomOut", "slideLeft", "slideRight"];
                return choices[Math.floor(Math.random() * choices.length)];
            }
            return "fade";
        }

        // Entrance for a newly applied layer
        function resolveEntranceMode() {
            return MatusWallpaperService.applyUsesTransition ? resolveTransitionMode() : "none";
        }

        function scaleForMode(mode) {
            return mode === "zoomIn" ? 0.9 : mode === "zoomOut" ? 1.1 : 1.0;
        }

        function startXForMode(mode) {
            if (mode === "slideLeft")
                return -Math.round(bgRoot.width > 0 ? bgRoot.width * 0.12 : 200);
            if (mode === "slideRight")
                return Math.round(bgRoot.width > 0 ? bgRoot.width * 0.12 : 200);
            return 0;
        }

        // Layer the current wallpaper on a fresh layer, fading in on top once ready.
        function showCurrent() {
            if (currentPath === "" || currentPath === undefined)
                return;
            // Carousel previews use configured preview transition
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

            // 2. Not previewing, returning from a cancelled preview back to the
            // unchanged appliedLayer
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
            // stack the new one.
            if (appliedLayer !== null && appliedLayer !== currentLayer) {
                appliedLayer.destroy();
                appliedLayer = null;
            }
            createStillLayer(false, resolveEntranceMode());
        }

        // Still layers swap immediately, carousel previews use previewTransition
        function createStillLayer(previewing, entranceMode) {
            const animated = MatusWallpaperService.isAnimated(currentPath);
            const sourceUrl = animated ? MatusWallpaperService.previewUrlFor(currentPath) : currentPath;
            if (animated)
                MatusWallpaperService.ensureThumb(currentPath);
            const mode = previewing ? resolvePreviewTransitionMode() : (entranceMode !== undefined ? entranceMode : resolveTransitionMode());
            currentLayer = wallpaperLayerComp.createObject(staticWallpaperContainer, {
                "host": bgRoot,
                "source": sourceUrl,
                "fallbackSource": animated ? MatusWallpaperService.thumbUrl(currentPath) : defaultWallpaper,
                "baseFallback": defaultWallpaper,
                "startScale": scaleForMode(mode),
                "startX": startXForMode(mode),
                "skipEntrance": mode === "none"
            });
            if (!previewing)
                appliedLayer = currentLayer;
        }

        // Recompute-and-latch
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
            if (walldRendering)
                hideSurfaceTimer.restart();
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

        Connections {
            function onPreviewPathChanged() {
                showCurrent();
            }

            target: MatusWallpaperService
        }

        Connections {
            function onParallaxEnabledChanged() {
                // Swap the layer stack between the delegated still and the
                // parallax-rendered one
                showCurrent();
            }

            target: MatusConfig.wallpaper
        }

        Connections {
            function onThumbReady(path) {
                if (currentLayer && MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(currentPath) && currentLayer.source !== MatusWallpaperService.previewUrlFor(currentPath))
                    currentLayer.retryPoster(MatusWallpaperService.previewUrlFor(currentPath));
            }

            target: MatusWallpaperService
        }

        // Unmaps the bottom layer surface once walld's renderer is confirmed
        Timer {
            id: hideSurfaceTimer

            interval: 350
            onTriggered: {
                if (bgRoot.walldRendering)
                    bgRoot.delegatedSurfaceHidden = true;
            }
        }

        // Fallback behind the wallpaper
        Rectangle {
            id: baseColor

            anchors.fill: parent
            color: Theming.surface
            visible: !bgRoot.walldRendering
            z: -1
        }

        // Oversized pannable plane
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
        }

        // createObject() wrapper
        Component {
            id: wallpaperLayerComp

            WallpaperLayer {}
        }
    }

    // One fresh layer per change
    component WallpaperLayer: Image {
        id: wpLayer

        // --- Public API ---
        required property var host
        required property url fallbackSource
        required property url baseFallback
        required property real startScale
        property real startX: 0
        property bool skipEntrance: false
        readonly property bool layerReady: status === Image.Ready
        readonly property alias layerTranslate: layerTranslate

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
        asynchronous: true
        cache: true
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        opacity: skipEntrance ? 1 : 0
        transform: Translate {
            id: layerTranslate

            x: wpLayer.startX
        }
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

        // Entrance/exit crossfade
        WallpaperLayerLifecycle {
            id: lifecycle

            target: wpLayer
            host: wpLayer.host
        }
    }
}
