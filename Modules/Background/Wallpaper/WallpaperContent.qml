pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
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
        Component.onCompleted: wallpaper1.source = currentPath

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

        // Dual image layers; visibility/z swapped by the crossfade animations.
        Item {
            id: staticWallpaperContainer

            anchors.fill: parent
            z: 1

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
