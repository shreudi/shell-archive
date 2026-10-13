pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Live animated wallpaper layer — delegates video decoding and rendering to
// skwd-walld beneath the transparent shell surface, or plays GIFs in-shell via
// AnimatedImage. Created only for the APPLIED wallpaper (previews render stills).
// The poster still frame bridges the gap until media is ready.
Item {
    id: root

    // --- Public API ---
    required property var host
    required property url source
    required property real startScale
    required property bool skipEntrance

    // --- Local State ---

    // Media readiness: hides the poster, starts the entrance, gates host teardown
    property bool layerReady: false
    property bool entranceStarted: false
    property bool mediaFailed: false

    readonly property bool isLive: true
    readonly property bool isGif: source.toString().toLowerCase().endsWith(".gif")
    readonly property bool isDelegated: !isGif && MatusWallpaperService.delegated(root.source)
    readonly property bool isFullscreen: Boolean(host && host.fullscreen)

    // Plays only while current, unlocked, awake, not eco-paused/fullscreen
    readonly property bool mediaActive: (host.currentLayer === root || host.appliedLayer === root) && MatusWallpaperService.liveAllowed() && !isFullscreen && !MatusLockService.locked && !MatusIdleService.screenIsOff && !MatusWallpaperService.ecoPauseActive
    readonly property bool playAllowed: mediaActive && !lifecycle.covered

    function syncDelegation() {
        if (!root.isDelegated)
            return;
        MatusWallpaperService.applyToWalld(root.source);
        // Only trust a matching walldAppliedPath while walld is actually
        // connected — a stale path from a dead walld must not hide our surface.
        if (MatusWallpaperService.walldConnected && MatusWallpaperService.walldAppliedPath === MatusWallpaperService.cleanPath(root.source))
            root.layerReady = true;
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
        if (root.isDelegated)
            root.syncDelegation();
        else if (root.isGif && root.mediaActive)
            gifActivateTimer.restart();
    }

    onIsDelegatedChanged: {
        if (root.isDelegated)
            root.syncDelegation();
    }

    onLayerReadyChanged: {
        if (root.layerReady)
            root.startEntrance();
    }

    onMediaActiveChanged: {
        if (!mediaActive) {
            gifActivateTimer.stop();
            if (root.isGif)
                root.layerReady = false;
        } else if (root.isGif) {
            gifActivateTimer.restart();
        }
    }

    // Walld listener: lifts the poster when walld confirms readiness, and
    // re-bridges it on failures, deliberate stops, or walld going away —
    // the surface must never unmap over a dead walld (black desktop).
    Connections {
        function onWalldApplied(path, output) {
            if (root.isDelegated && (path === "" || MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(root.source))) {
                root.mediaFailed = false;
                root.layerReady = true;
            }
        }

        function onWalldApplyFailed(path, error) {
            if (root.isDelegated && (path === "" || MatusWallpaperService.cleanPath(path) === MatusWallpaperService.cleanPath(root.source))) {
                // Still-frame degrade: keep the surface mapped with the poster up.
                root.mediaFailed = true;
                root.layerReady = false;
                root.startEntrance();
            }
        }

        function onWalldStopped() {
            if (root.isDelegated) {
                root.layerReady = false;
                root.mediaFailed = false;
            }
        }

        function onWalldConnectedChanged() {
            if (!MatusWallpaperService.walldConnected && root.isDelegated) {
                root.layerReady = false;
                root.mediaFailed = false;
            }
        }

        target: MatusWallpaperService
    }

    // Safety fallback: prevents staying stuck on poster if walld is slow to
    // confirm. Gated on connectivity and no failure — a missing/crashed walld
    // must keep the poster (still-frame degrade), never unmap the surface.
    // 3s so a cold renderer start (vulkan/4K probe) can finish beneath the
    // poster before it fades — 1s could unmap the surface over a not-yet-
    // rendering walld (bounded black flash).
    Timer {
        id: fallbackReadyTimer

        interval: 3000
        running: root.isDelegated && !root.layerReady && !root.mediaFailed && MatusWallpaperService.walldConnected
        onTriggered: {
            if (root.isDelegated && !root.layerReady && !root.mediaFailed && MatusWallpaperService.walldConnected)
                root.layerReady = true;
        }
    }

    // Poster still frame bridges the startup / transition gap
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
        // Stays visible on lock request so the lock transition is seamless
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

    // In-shell GIF player loader (GIFs only — video delegates to skwd-walld)
    Loader {
        id: mediaLoader

        anchors.fill: parent
        asynchronous: true
        active: false
        sourceComponent: root.isGif ? gifComponent : null
    }

    Timer {
        id: gifActivateTimer

        interval: 300
        running: false
        onTriggered: {
            if (root.mediaActive && root.isGif)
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
}
