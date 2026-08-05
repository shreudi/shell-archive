pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen wallpaper renderer on the bottommost Wayland layer.
// Dual Image cross-fade with random transition modes (port of nandoroid Background.qml).
// Binds directly to MatusConfig.wallpaperPath; recolor is triggered separately by
// MatusWallpaperService.applyWallpaper (matugen → Theming.qml FileView watcher).
Variants {
    id: root

    // Anchor: force the wallpaper service singleton to instantiate at boot so its
    // startup matugen + current-wallpaper symlink hooks fire (singleton loads on
    // first reference — see AGENTS.md "Service startup"). Unused binding by design.
    property string _wpServiceAnchor: MatusWallpaperService.currentPath

    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData
        // Empty until config loads (black backdrop shows); the bundled default is
        // only resolved once config has loaded AND no path is configured — avoids
        // a default→saved wallpaper flash at boot.
        property string currentPath: {
            if (!MatusConfig.configLoaded)
                return "";
            if (MatusConfig.wallpaperPath.length > 0)
                return MatusConfig.wallpaperPath;
            return Qt.resolvedUrl("../../assets/wallpaper/matushell.png");
        }
        property string currentTransitionMode: "fade"
        readonly property var transitionModes: ["fade", "zoomIn", "zoomOut", "slideUp", "slideDown", "slideLeft", "slideRight"]

        function resolveTransitionMode() {
            var pref = MatusConfig.wallpaperTransition;
            if (pref === "fade")
                return "fade";
            if (pref === "zoom")
                return Math.random() < 0.5 ? "zoomIn" : "zoomOut";
            if (pref === "slide") {
                const slides = ["slideUp", "slideDown", "slideLeft", "slideRight"];
                return slides[Math.floor(Math.random() * slides.length)];
            }
            if (transitionModes.includes(pref))
                return pref;
            return transitionModes[Math.floor(Math.random() * transitionModes.length)];
        }

        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "matushell:wallpaper"
        // ponytail: pure black window behind the image so the first frame is a
        // true black screen (matches Caelestia Background.qml) instead of a
        // flash of the previous frame or compositor default. The baseColor
        // Rectangle below handles in-card fallback during normal crossfades.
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

            if (wallpaper1.visible) {
                wallpaper2.source = currentPath;
                if (wallpaper2.status === Image.Ready)
                    transAnim2.restart();
                else {
                    const conn = status => {
                        if (wallpaper2.status === Image.Ready) {
                            transAnim2.restart();
                            wallpaper2.statusChanged.disconnect(conn);
                        }
                    };
                    wallpaper2.statusChanged.connect(conn);
                }
            } else {
                wallpaper1.source = currentPath;
                if (wallpaper1.status === Image.Ready)
                    transAnim1.restart();
                else {
                    const conn = status => {
                        if (wallpaper1.status === Image.Ready) {
                            transAnim1.restart();
                            wallpaper1.statusChanged.disconnect(conn);
                        }
                    };
                    wallpaper1.statusChanged.connect(conn);
                }
            }
        }

        // Fallback solid color behind the wallpaper (visible while loading, on
        // decode error, or before the user picks their first image).
        Rectangle {
            id: baseColor

            anchors.fill: parent
            color: Theming.surface
            z: -1
        }

        Item {
            id: staticWallpaperContainer

            anchors.fill: parent
            z: 1

            Image {
                id: wallpaper1

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                visible: true
                z: 1
                opacity: 1
                scale: 1.0
                transformOrigin: Item.Center
                onStatusChanged: if (status === Image.Error) {
                    var dp = Qt.resolvedUrl("../../assets/wallpaper/matushell.png");
                    if (source !== dp)
                        source = dp;
                }
            }

            Image {
                id: wallpaper2

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                visible: false
                z: 1
                opacity: 0
                scale: 1.0
                transformOrigin: Item.Center
                onStatusChanged: if (status === Image.Error) {
                    var dp = Qt.resolvedUrl("../../assets/wallpaper/matushell.png");
                    if (source !== dp)
                        source = dp;
                }
            }
        }

        // Hardcoded transition timings (500ms opacity OutCubic, 700ms spatial
        // OutExpo). Intentionally not tokenized: these are unique to the
        // wallpaper-crossfade values and only appear in this file.
        SequentialAnimation {
            id: transAnim1

            ScriptAction {
                script: {
                    wallpaper1.visible = true;
                    wallpaper1.z = 2;
                    wallpaper2.z = 1;
                    wallpaper1.x = 0;
                    wallpaper1.y = 0;
                }
            }
            ParallelAnimation {
                NumberAnimation {
                    target: wallpaper1
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 500
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: wallpaper1
                    property: "scale"
                    from: bgRoot.currentTransitionMode === "zoomIn" ? 0.9 : (bgRoot.currentTransitionMode === "zoomOut" ? 1.1 : 1.0)
                    to: 1.0
                    duration: 700
                    easing.type: Easing.OutExpo
                }
                NumberAnimation {
                    target: wallpaper1
                    property: "y"
                    from: bgRoot.currentTransitionMode === "slideUp" ? (bgRoot.height * 0.15) : (bgRoot.currentTransitionMode === "slideDown" ? -(bgRoot.height * 0.15) : 0)
                    to: 0
                    duration: 700
                    easing.type: Easing.OutExpo
                }
                NumberAnimation {
                    target: wallpaper1
                    property: "x"
                    from: bgRoot.currentTransitionMode === "slideLeft" ? (bgRoot.width * 0.15) : (bgRoot.currentTransitionMode === "slideRight" ? -(bgRoot.width * 0.15) : 0)
                    to: 0
                    duration: 700
                    easing.type: Easing.OutExpo
                }
            }
            ScriptAction {
                script: {
                    wallpaper2.visible = false;
                    wallpaper2.opacity = 0;
                    wallpaper2.scale = 1.0;
                    wallpaper2.x = 0;
                    wallpaper2.y = 0;
                }
            }
        }

        SequentialAnimation {
            id: transAnim2

            ScriptAction {
                script: {
                    wallpaper2.visible = true;
                    wallpaper2.z = 2;
                    wallpaper1.z = 1;
                    wallpaper2.x = 0;
                    wallpaper2.y = 0;
                }
            }
            ParallelAnimation {
                NumberAnimation {
                    target: wallpaper2
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 500
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: wallpaper2
                    property: "scale"
                    from: bgRoot.currentTransitionMode === "zoomIn" ? 0.9 : (bgRoot.currentTransitionMode === "zoomOut" ? 1.1 : 1.0)
                    to: 1.0
                    duration: 700
                    easing.type: Easing.OutExpo
                }
                NumberAnimation {
                    target: wallpaper2
                    property: "y"
                    from: bgRoot.currentTransitionMode === "slideUp" ? (bgRoot.height * 0.15) : (bgRoot.currentTransitionMode === "slideDown" ? -(bgRoot.height * 0.15) : 0)
                    to: 0
                    duration: 700
                    easing.type: Easing.OutExpo
                }
                NumberAnimation {
                    target: wallpaper2
                    property: "x"
                    from: bgRoot.currentTransitionMode === "slideLeft" ? (bgRoot.width * 0.15) : (bgRoot.currentTransitionMode === "slideRight" ? -(bgRoot.width * 0.15) : 0)
                    to: 0
                    duration: 700
                    easing.type: Easing.OutExpo
                }
            }
            ScriptAction {
                script: {
                    wallpaper1.visible = false;
                    wallpaper1.opacity = 0;
                    wallpaper1.scale = 1.0;
                    wallpaper1.x = 0;
                    wallpaper1.y = 0;
                }
            }
        }
    }
}
