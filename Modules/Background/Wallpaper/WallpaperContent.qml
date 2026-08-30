pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper renderer on the bottommost Wayland layer.
// Dual-Image cross-fade with random transition modes (port of nandoroid Background.qml).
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
            if (MatusConfig.wallpaperPath.length > 0)
                return MatusConfig.wallpaperPath;
            return defaultWallpaper;
        }
        readonly property url defaultWallpaper: Qt.resolvedUrl("../../assets/wallpaper/matushell.png")
        property string currentTransitionMode: "fade"
        readonly property var transitionModes: ["fade", "zoomIn", "zoomOut"]

        // --- Parallax State ---

        // end4-style workspace parallax: the wallpaper container is oversized by
        // parallaxZoom and panned across the overscan slack, so each workspace maps
        // to a fixed offset along the image (direction is implicit in the mapping).
        readonly property bool parallaxActive: MatusConfig.wallpaperParallaxEnabled && MatusConfig.wallpaperParallaxZoom > 1.0
        readonly property real parallaxZoom: parallaxActive ? MatusConfig.wallpaperParallaxZoom : 1.0
        // Fixed chunk of 10 workspace steps, deliberately decoupled from the
        // MaterialWorkspaces pager (which wraps at 6): a fixed count keeps the pan
        // step stable no matter how many workspaces exist (end4 derived the total
        // from the window list, which made the wallpaper jump on window events).
        readonly property int parallaxChunkSize: 10
        // Half a workspace-step of shift when the launcher or a side popout opens
        // (in fraction space, so independent of zoom).
        readonly property real parallaxOpenNudge: 1 / (parallaxChunkSize - 1) / 2

        // Per-screen active workspace; special/negative ids clamp to position 0.
        readonly property int parallaxWsId: {
            const wsId = Hyprland.monitorFor(modelData)?.activeWorkspace?.id;
            return wsId >= 1 ? wsId : 1;
        }
        readonly property real parallaxWorkspaceFraction: ((parallaxWsId - 1) % parallaxChunkSize) / (parallaxChunkSize - 1)

        // The overlay slot and drawers in MatusOverlays are global, but the unified
        // shell hosts popouts and the launcher only on the bar screen — every other
        // screen's wallpaper must ignore the nudge entirely.
        readonly property bool parallaxIsBarScreen: MatusOverlays.barContent?.screen === modelData
        readonly property real parallaxNudge: parallaxIsBarScreen ? parallaxOpenNudge : 0

        // Nudge engagement follows the overlay's logical open state, not the
        // registry slot: the slot survives until finishSlide() so the popout
        // background can animate out, but the wallpaper must start settling the
        // moment the panel starts closing (isOpen flips at close-start),
        // mirroring how opening engages the nudge immediately.
        readonly property bool parallaxOverlayEngaged: MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.isOpen

        // Depth rule: foreground panels slide in from an edge, so the wallpaper
        // shifts the opposite way. Right popout -> +X, left popout -> -X; top-dropping
        // middle popouts -> +Y, the bottom-rising launcher -> -Y (both from the
        // centered 0.5 baseline that keeps vertical overscan symmetric).
        readonly property real parallaxNudgeX: (parallaxOverlayEngaged && MatusOverlays.activeOverlay.isRight ? parallaxNudge : 0) - (parallaxOverlayEngaged && MatusOverlays.activeOverlay.isLeft ? parallaxNudge : 0)
        readonly property real parallaxNudgeY: (parallaxOverlayEngaged && MatusOverlays.activeOverlay.isMiddle ? parallaxNudge : 0) - (MatusOverlays.drawersContent?.launcherActive ? parallaxNudge : 0)

        // Latched pan fractions: seeded by a binding for the boot position, then
        // written ONLY by the recompute handlers below so the slow-settle decision
        // is always made before the pan target moves (no reliance on QML handler
        // vs binding evaluation order).
        property real parallaxFractionX: Math.max(0, Math.min(1, parallaxWorkspaceFraction + parallaxNudgeX))
        property real parallaxFractionY: Math.max(0, Math.min(1, 0.5 + parallaxNudgeY))

        // Slow drift back when a popout/launcher closes: a nudge magnitude decrease
        // means release (settle over the longer duration); an increase/equal nudge
        // or a workspace switch keeps the regular pan. Per-axis flags — a single
        // shared flag gets overwritten when X and Y change in the same turn (e.g.
        // a side popout swapped for a middle one), mis-timing the other axis.
        property bool parallaxSettlingX: false
        property bool parallaxSettlingY: false
        property real parallaxPrevNudgeX: 0
        property real parallaxPrevNudgeY: 0
        // Hardcoded like the crossfade timings — unique to wallpaper parallax.
        readonly property int parallaxSettleDuration: Math.max(1, Math.round(900 * MatusConfig.animSpeedScale / 100))

        function resolveTransitionMode() {
            const pref = MatusConfig.wallpaperTransition;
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

        // Recompute-and-latch handlers: classify the change first (nudge release
        // -> slow settle, anything else -> regular pan), then move the latched
        // pan fraction.
        onParallaxNudgeXChanged: {
            parallaxSettlingX = Math.abs(parallaxNudgeX) < Math.abs(parallaxPrevNudgeX);
            parallaxPrevNudgeX = parallaxNudgeX;
            parallaxFractionX = Math.max(0, Math.min(1, parallaxWorkspaceFraction + parallaxNudgeX));
        }

        onParallaxNudgeYChanged: {
            parallaxSettlingY = Math.abs(parallaxNudgeY) < Math.abs(parallaxPrevNudgeY);
            parallaxPrevNudgeY = parallaxNudgeY;
            parallaxFractionY = Math.max(0, Math.min(1, 0.5 + parallaxNudgeY));
        }

        onParallaxWorkspaceFractionChanged: {
            parallaxSettlingX = false;
            parallaxFractionX = Math.max(0, Math.min(1, parallaxWorkspaceFraction + parallaxNudgeX));
        }

        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "matushell:wallpaper"
        // ponytail: pure black so the first frame is a true black screen (matches
        // Caelestia Background.qml) instead of a flash of the previous frame or
        // compositor default. The baseColor Rectangle handles in-card fallback.
        color: "black"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        Component.onCompleted: {
            wallpaper1.source = currentPath;
            // Seed the release classifiers so a wallpaper window spawned while a
            // popout is already open (monitor hotplug) doesn't misclassify its
            // first close as a non-settle.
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

        // Dual image layers on an oversized, pannable plane: x/y pans the container
        // across the overscan slack (parallax), while the crossfade visibility/z swap
        // and zoom animations run on the images inside so both effects compose.
        // Behaviors are non-overshoot — an overshoot curve could pan past the slack
        // and reveal wallpaper edges — and only run while parallax is active, so
        // toggling the feature snaps instead of animating.
        Item {
            id: staticWallpaperContainer

            width: parent.width * bgRoot.parallaxZoom
            height: parent.height * bgRoot.parallaxZoom
            x: -(width - parent.width) * bgRoot.parallaxFractionX
            y: -(height - parent.height) * bgRoot.parallaxFractionY
            z: 1

            Behavior on x {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: bgRoot.parallaxSettlingX ? bgRoot.parallaxSettleDuration : Theming.plainDurationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
                }
            }

            Behavior on y {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: bgRoot.parallaxSettlingY ? bgRoot.parallaxSettleDuration : Theming.plainDurationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
                }
            }

            Behavior on width {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: Theming.plainDurationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
                }
            }

            Behavior on height {
                enabled: bgRoot.parallaxActive

                NumberAnimation {
                    duration: Theming.plainDurationLong4
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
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
