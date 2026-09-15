pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper renderer on the bottommost Wayland layer.
// Dual-Image cross-fade with random transition modes,
// hosted on an oversized plane that pans with workspaces/panels for parallax.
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

        // --- Local State ---

        // Empty until config loads so the bundled default isn't shown when a saved
        // path exists (avoids default→saved wallpaper flash at boot).
        property string currentPath: {
            if (!MatusConfig.configLoaded)
                return "";
            if (MatusConfig.wallpaper.path.length > 0)
                return MatusConfig.wallpaper.path;
            return defaultWallpaper;
        }
        readonly property url defaultWallpaper: Qt.resolvedUrl("../../assets/wallpaper/matushell.png")
        property string currentTransitionMode: "fade"
        readonly property var transitionModes: ["fade", "zoomIn", "zoomOut"]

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
        readonly property real parallaxNudge: parallaxIsBarScreen ? parallaxOpenNudge : 0

        // Follows the overlay's logical open state, not the registry slot (which
        // survives until finishSlide() for the close animation) — isOpen flips at
        // close-start so the settle runs while the panel slides away.
        readonly property bool parallaxOverlayEngaged: MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.isOpen

        // Depth rule: wallpaper shifts opposite to the panel's entry edge — right
        // popout +X, left -X, middle +Y, launcher -Y — from the centered 0.5 Y
        // baseline that keeps vertical overscan symmetric.
        readonly property real parallaxNudgeX: (parallaxOverlayEngaged && MatusOverlays.activeOverlay.isRight ? parallaxNudge : 0) - (parallaxOverlayEngaged && MatusOverlays.activeOverlay.isLeft ? parallaxNudge : 0)
        readonly property real parallaxNudgeY: (parallaxOverlayEngaged && MatusOverlays.activeOverlay.isMiddle ? parallaxNudge : 0) - (MatusOverlays.drawersContent?.launcherActive ? parallaxNudge : 0)

        // Extra zoom (optional) when the launcher is opened.
        // Applied as a Scale transform, not width/height — animating size would
        // re-derive x/y every frame and make the pan Behaviors chase the zoom.
        readonly property real parallaxExtraZoom: (parallaxActive && MatusConfig.wallpaper.parallaxExtraZoom && parallaxIsBarScreen && MatusOverlays.drawersContent?.launcherActive === true) ? MatusConfig.wallpaper.parallaxExtraZoomAmount : 1.0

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

        // Swap to the hidden image layer: set source, then crossfade once decoded
        // (immediately if cached, otherwise after statusChanged fires Ready).
        function crossfadeTo(image) {
            const anim = image === wallpaper1 ? transAnim1 : transAnim2;
            image.source = currentPath;
            if (image.status === Image.Ready) {
                anim.restart();
                return;
            }
            const conn = status => {
                if (image.status === Image.Ready) {
                    anim.restart();
                    image.statusChanged.disconnect(conn);
                }
            };
            image.statusChanged.connect(conn);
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
            wallpaper1.source = currentPath;
            // Seed the release classifiers: a window spawned mid-popout (hotplug)
            // must not misclassify its first close as a non-settle.
            parallaxPrevNudgeX = parallaxNudgeX;
            parallaxPrevNudgeY = parallaxNudgeY;
        }

        onCurrentPathChanged: {
            if (currentPath === "" || currentPath === undefined)
                return;

            currentTransitionMode = resolveTransitionMode();
            crossfadeTo(wallpaper1.visible ? wallpaper2 : wallpaper1);
        }

        // Fallback behind the wallpaper (loading, decode error, no image picked yet).
        Rectangle {
            id: baseColor

            anchors.fill: parent
            color: Theming.surface
            z: -1
        }

        // Dual image layers on an oversized, pannable plane: x/y pans across the
        // overscan slack while crossfades compose on the images inside. Curves must
        // be non-overshoot (overshoot reveals wallpaper edges), and Behaviors only
        // run while parallax is active so toggling the feature snaps, not animates.
        Item {
            id: staticWallpaperContainer

            width: parent.width * bgRoot.parallaxZoom
            height: parent.height * bgRoot.parallaxZoom
            scale: bgRoot.parallaxExtraZoom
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

            WallpaperImage {
                id: wallpaper1

                fallbackSource: bgRoot.defaultWallpaper
                visible: true
                opacity: 1
            }

            WallpaperImage {
                id: wallpaper2

                fallbackSource: bgRoot.defaultWallpaper
                visible: false
                opacity: 0
            }
        }

        CrossfadeAnimation {
            id: transAnim1

            incoming: wallpaper1
            outgoing: wallpaper2
            startScale: bgRoot.scaleForMode(bgRoot.currentTransitionMode)
        }

        CrossfadeAnimation {
            id: transAnim2

            incoming: wallpaper2
            outgoing: wallpaper1
            startScale: bgRoot.scaleForMode(bgRoot.currentTransitionMode)
        }
    }

    // Wallpaper layer with built-in fallback to the bundled default on decode error.
    component WallpaperImage: Image {
        id: wallpaperImage

        required property url fallbackSource

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        z: 1
        scale: 1.0
        onStatusChanged: if (status === Image.Error && source !== wallpaperImage.fallbackSource)
            source = wallpaperImage.fallbackSource
    }

    // Hardcoded transition timings (500ms opacity OutCubic, 700ms spatial OutExpo).
    // Intentionally not tokenized — unique to wallpaper crossfade, only appears here.
    // Raises `incoming` above `outgoing`, animates opacity + zoom scale, resets `outgoing`.
    component CrossfadeAnimation: SequentialAnimation {
        id: crossfade

        required property Item incoming
        required property Item outgoing
        // Zoom start scale: 0.9 zoomIn / 1.1 zoomOut / 1.0 plain fade.
        required property real startScale

        ScriptAction {
            script: {
                crossfade.incoming.visible = true;
                crossfade.incoming.z = 2;
                crossfade.outgoing.z = 1;
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: crossfade.incoming
                property: "opacity"
                from: 0
                to: 1
                duration: 500
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: crossfade.incoming
                property: "scale"
                from: crossfade.startScale
                to: 1.0
                duration: 700
                easing.type: Easing.OutExpo
            }
        }
        ScriptAction {
            script: {
                crossfade.outgoing.visible = false;
                crossfade.outgoing.opacity = 0;
                crossfade.outgoing.scale = 1.0;
            }
        }
    }
}
