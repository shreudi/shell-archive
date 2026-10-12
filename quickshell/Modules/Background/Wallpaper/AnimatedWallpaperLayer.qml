pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import qs.Core
import qs.Services

// Live animated wallpaper layer — video (MediaPlayer + VideoOutput) or GIF
// (AnimatedImage) inside the oversized parallax container. Created ONLY for
// the applied animated wallpaper; carousel previews render the daemon's
// extracted static frame instead so scrolling never churns players. A poster
// frame (the same extracted static) bridges the gap until media frames paint.
// The file-level QtMultimedia import loads lazily with this layer, so
// static-only setups never pay for the multimedia plugin.
Item {
    id: root

    // --- Public API ---
    required property var host
    required property url source
    required property real startScale
    required property bool skipEntrance

    // --- Local State ---

    // True once media frames actually paint; hides the poster and drives the
    // host's superseded-layer teardown timer.
    property bool layerReady: false
    property bool entranceStarted: false
    property bool mediaFailed: false

    // True: live player layer
    readonly property bool isLive: true

    readonly property bool isGif: source.toString().toLowerCase().endsWith(".gif")

    // Covered by an ephemeral preview layer while in the carousel/picker
    readonly property bool isCoveredByPreview: Boolean(host && host.appliedLayer === root && host.previewActive)

    // Fullscreen on this monitor unloads the media player to save VRAM and CPU/GPU decode
    // for games and fullscreen apps, falling back to the extracted static poster frame.
    readonly property bool isFullscreen: Boolean(host && host.fullscreen)

    // Plays only while current, unlocked, awake, not eco-paused, live allowed, and not in
    // fullscreen. Proxy URL when resolved, else the original file.
    readonly property bool mediaActive: (host.currentLayer === root || host.appliedLayer === root) && MatusWallpaperService.liveAllowed() && !isFullscreen && !MatusLockService.locked && !MatusIdleService.screenIsOff && !MatusWallpaperService.ecoPauseActive
    readonly property bool playAllowed: mediaActive && !isCoveredByPreview
    readonly property url playbackSource: MatusWallpaperService.playbackUrlFor(root.source)

    function syncPlayable() {
        if (root.isGif)
            return;
        MatusWallpaperService.ensurePlayable(root.source);
    }

    function startEntrance() {
        if (root.entranceStarted || root.skipEntrance)
            return;
        root.entranceStarted = true;
        enterAnim.restart();
    }

    function fadeOutAndDestroy() {
        enterAnim.stop();
        exitAnim.restart();
    }

    anchors.fill: parent
    opacity: root.skipEntrance ? 1 : 0
    scale: root.skipEntrance ? 1.0 : root.startScale

    Component.onCompleted: {
        if (root.mediaActive)
            mediaActivateTimer.restart();
        root.syncPlayable();
    }

    Component.onDestruction: {
        mediaLoader.active = false;
    }

    onLayerReadyChanged: if (root.layerReady)
        root.startEntrance()

    // Proxy landing swaps the player source: drop to the poster for the
    // handoff (it fades out again on the new stream's first frames) and
    // request the current caps in case the mode changed mid-transcode.
    onPlaybackSourceChanged: {
        if (root.layerReady)
            root.layerReady = false;
        root.syncPlayable();
    }

    onMediaActiveChanged: {
        if (!mediaActive) {
            mediaActivateTimer.stop();
            mediaLoader.active = false;
            root.layerReady = false;
        } else {
            mediaActivateTimer.restart();
        }
    }

    // The ensure is fire-and-forget: if the socket was down at creation,
    // retry once it connects instead of playing full-res forever.
    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                root.syncPlayable();
        }

        target: MatusDaemonService
    }

    Image {
        id: poster

        z: 1
        anchors.fill: parent
        source: MatusWallpaperService.previewUrlFor(root.source)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // cache: true to share stillImage with lockscreen
        cache: true
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        // switch to the still image directly on lock request during workspace switch
        // so the transition to the lock surface is seamless
        opacity: (!root.mediaActive || MatusLockService.lockPending || !root.layerReady || root.mediaFailed) ? 1 : 0
        visible: opacity > 0

        // Fallback chain: preview frame → 400px thumb → transparent (media
        // covers eventually). Entrance fade starts on the first ready frame or
        // once nothing is left to wait for, and thumb_ready retries a failed
        // load after the daemon extracts the artifacts.
        onStatusChanged: {
            if (status === Image.Ready) {
                root.startEntrance();
                return;
            }
            if (status !== Image.Error)
                return;
            var thumb = MatusWallpaperService.thumbUrl(root.source);
            if (source !== thumb) {
                source = thumb;
            } else if (root.host && root.host.defaultWallpaper && source !== root.host.defaultWallpaper) {
                source = root.host.defaultWallpaper;
                root.startEntrance();
            } else {
                root.startEntrance();
                MatusWallpaperService.ensureThumb(root.source);
            }
        }

        Connections {
            function onThumbReady(path) {
                if (poster.status !== Image.Ready && MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(root.source)) {
                    poster.source = "";
                    poster.source = MatusWallpaperService.previewUrlFor(root.source);
                }
            }

            target: MatusWallpaperService
        }

        Behavior on opacity {
            enabled: root.mediaActive

            NumberAnimation {
                duration: MatusMotion.durationDefaultEffects
            }
        }
    }

    // Media starts shortly after the layer appears
    Loader {
        id: mediaLoader

        anchors.fill: parent
        asynchronous: true
        active: false
        sourceComponent: root.isGif ? gifComponent : videoComponent
    }

    Timer {
        id: mediaActivateTimer

        interval: 300
        running: false
        onTriggered: {
            if (root.mediaActive)
                mediaLoader.active = true;
        }
    }

    // Hardcoded entrance timings mirror WallpaperLayer (500ms opacity OutCubic,
    // 700ms zoom OutExpo) — unique to the wallpaper crossfade, intentionally
    // not tokenized.
    ParallelAnimation {
        id: enterAnim

        NumberAnimation {
            target: root
            property: "opacity"
            from: 0
            to: 1
            duration: 500
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: root
            property: "scale"
            from: root.startScale
            to: 1.0
            duration: 700
            easing.type: Easing.OutExpo
        }
    }

    NumberAnimation {
        id: exitAnim

        target: root
        property: "opacity"
        to: 0
        duration: 350
        easing.type: Easing.OutCubic
        onFinished: root.destroy()
    }

    // Superseded layer: linger only until the newest layer is ready, then clear
    // out after its entrance has visibly completed (mirrors WallpaperLayer).
    Timer {
        running: !root.isCoveredByPreview && root.host.currentLayer !== null && root.host.currentLayer !== root && root.host.currentLayer.layerReady === true
        interval: 750
        onTriggered: root.destroy()
    }

    // Safety fallback: ensure superseded layers are destroyed even if the new layer stalls
    Timer {
        running: !root.isCoveredByPreview && root.host.currentLayer !== null && root.host.currentLayer !== root
        interval: 6000
        onTriggered: root.destroy()
    }

    Component {
        id: gifComponent

        AnimatedImage {
            anchors.fill: parent
            asynchronous: true
            cache: false
            fillMode: AnimatedImage.PreserveAspectCrop
            playing: root.playAllowed
            source: root.source
            Component.onDestruction: {
                source = "";
            }
            onStatusChanged: {
                if (status === AnimatedImage.Ready) {
                    root.layerReady = true;
                } else if (status === AnimatedImage.Error) {
                    root.mediaFailed = true;
                    root.layerReady = true;
                }
            }
        }
    }

    Component {
        id: videoComponent

        Item {
            id: videoHost

            function syncPlayback() {
                if (root.playAllowed && player.source.toString() !== "")
                    player.play();
                else
                    player.pause();
            }

            anchors.fill: parent

            Component.onCompleted: syncPlayback()

            Component.onDestruction: {
                player.stop();
                player.source = "";
            }

            MediaPlayer {
                id: player

                source: root.playbackSource
                loops: MediaPlayer.Infinite
                videoOutput: output
                // No audioOutput, wallpapers are silent
                onSourceChanged: {
                    if (source.toString() !== "")
                        videoHost.syncPlayback();
                }
                // sourceRect only fires when the frame size changes value, and
                // KeepLastFrame keeps it non-zero, so a dimension-identical proxy
                // swap never re-fires it, playing with a frame already held is
                // the ready signal for that swap. A fresh activation holds no
                // frame yet (rect still empty), so it keeps waiting for
                // sourceRect and the entrance starts exactly on the first real
                // frame instead of racing the poster fade with a double anim.
                onPlaybackStateChanged: {
                    if (playbackState !== MediaPlayer.PlayingState || output.sourceRect.width <= 0)
                        return;
                    root.layerReady = true;
                }
                onErrorOccurred: function (error, errorString) {
                    if (player.source.toString() !== root.source.toString()) {
                        player.source = root.source;
                        videoHost.syncPlayback();
                        return;
                    }
                    root.mediaFailed = true;
                    root.layerReady = true;
                }
            }

            VideoOutput {
                id: output

                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
                endOfStreamPolicy: VideoOutput.KeepLastFrame

                // make sure to wait for layerReady before starting the entrance animation
                // otherwise a flash of the old wallpaper will be visible before the new one is ready
                onSourceRectChanged: {
                    if (sourceRect.width > 0 && sourceRect.height > 0 && !root.layerReady)
                        root.layerReady = true;
                }
            }

            Connections {
                function onPlayAllowedChanged() {
                    syncPlayback();
                }

                function onPlaybackSourceChanged() {
                    syncPlayback();
                }

                target: root
            }
        }
    }
}
