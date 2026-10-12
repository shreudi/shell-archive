pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import qs.Core
import qs.Services

// Live animated wallpaper layer — video or GIF inside the oversized parallax
// container, created only for the APPLIED wallpaper (previews render stills).
// The poster bridges the gap until media paints; importing QtMultimedia here
// keeps static-only setups off the multimedia plugin.
Item {
    id: root

    // --- Public API ---
    required property var host
    required property url source
    required property real startScale
    required property bool skipEntrance

    // --- Local State ---

    // First media paint: hides the poster, starts the entrance, gates the host teardown
    property bool layerReady: false
    property bool entranceStarted: false
    property bool mediaFailed: false

    readonly property bool isLive: true
    readonly property bool isGif: source.toString().toLowerCase().endsWith(".gif")
    readonly property bool isFullscreen: Boolean(host && host.fullscreen)

    // Plays only while current, unlocked, awake, not eco-paused/fullscreen
    readonly property bool mediaActive: (host.currentLayer === root || host.appliedLayer === root) && MatusWallpaperService.liveAllowed() && !isFullscreen && !MatusLockService.locked && !MatusIdleService.screenIsOff && !MatusWallpaperService.ecoPauseActive
    readonly property bool playAllowed: mediaActive && !lifecycle.covered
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
        lifecycle.enter();
    }

    function fadeOutAndDestroy() {
        lifecycle.fadeOutAndDestroy();
    }

    anchors.fill: parent
    opacity: root.skipEntrance ? 1 : 0
    scale: root.skipEntrance ? 1.0 : root.startScale

    Component.onCompleted: {
        if (root.mediaActive)
            mediaActivateTimer.restart();
        root.syncPlayable();
    }

    Component.onDestruction: mediaLoader.active = false

    onLayerReadyChanged: if (root.layerReady)
        root.startEntrance()

    // Proxy landed: drop to the poster during the swap, re-request caps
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

    // Fire-and-forget proxy request; retry once the daemon socket connects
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
        // cache: true shares the still with the lockscreen
        cache: true
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        // Stays up on lock request so the lock transition is seamless
        opacity: (!root.mediaActive || MatusLockService.lockPending || !root.layerReady || root.mediaFailed) ? 1 : 0
        visible: opacity > 0

        // Fallback chain: preview frame → thumb → default (thumb_ready retries)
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

    // Entrance/exit crossfade + superseded-layer retirement, shared with WallpaperLayer
    WallpaperLayerLifecycle {
        id: lifecycle

        target: root
        host: root.host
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

            // No bindable `playing`: sync playback to the gating flags imperatively
            function sync() {
                if (root.playAllowed && player.source.toString() !== "")
                    player.play();
                else
                    player.pause();
            }

            anchors.fill: parent

            Component.onCompleted: sync()

            Component.onDestruction: {
                player.stop();
                player.source = "";
            }

            MediaPlayer {
                id: player

                source: root.playbackSource
                loops: MediaPlayer.Infinite
                videoOutput: output
                // No audioOutput — wallpapers are silent
                onSourceChanged: if (source.toString() !== "")
                    sync()

                // KeepLastFrame holds sourceRect non-zero across proxy swaps, so
                // "playing with a frame already held" is the ready signal there;
                // a fresh activation waits for the first real frame. Firing early
                // (e.g. on playback state alone) fades the poster over an empty
                // video and flashes the layer beneath.
                onPlaybackStateChanged: {
                    if (playbackState !== MediaPlayer.PlayingState || output.sourceRect.width <= 0)
                        return;
                    root.layerReady = true;
                }

                // Proxy failed: revert to the original file, else park on the poster
                onErrorOccurred: function (error, errorString) {
                    if (source.toString() !== root.source.toString()) {
                        source = root.source;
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
                onSourceRectChanged: {
                    if (sourceRect.width > 0 && sourceRect.height > 0 && !root.layerReady)
                        root.layerReady = true;
                }
            }

            Connections {
                function onPlayAllowedChanged() {
                    sync();
                }

                target: root
            }
        }
    }
}
