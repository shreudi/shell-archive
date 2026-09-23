pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Audio visualiser card content: Full-art disc with a darkened center surface,
// sitting inside a mirrored radial halo whose spokes react to system audio.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    readonly property var player: MatusMprisService.activePlayer
    readonly property bool hasArt: player ? player.trackArtUrl.length > 0 : false
    readonly property bool isPlaying: player ? player.isPlaying : false

    // --- Layout & Geometry ---
    readonly property int discSize: Math.round(126 * Theming.paddingMultiplier)

    // Size for the darkened center surface recess
    readonly property int centerSurfaceSize: Math.round(discSize * 0.35)

    readonly property int ringGap: Math.round(2 * Theming.paddingMultiplier)
    readonly property real rootRadius: discSize / 2 + ringGap
    readonly property real maxMagnitude: Math.max(0, Math.min(width, height) / 2 - rootRadius - Math.round(4 * Theming.paddingMultiplier))
    readonly property int spokeCount: 56
    readonly property int binCount: spokeCount / 2
    readonly property int barWidth: Math.max(2, Math.round(3 * Theming.paddingMultiplier))
    readonly property int stubLength: Math.max(2, Math.round(3 * Theming.paddingMultiplier))

    // Hub and axle sizing
    readonly property int hubSize: Math.round(48 * Theming.paddingMultiplier)
    readonly property int hubToothWidth: Math.max(2, Math.round(4 * Theming.paddingMultiplier))
    readonly property int axleSize: Math.round(10 * Theming.paddingMultiplier)

    // --- Functions ---
    function resetEntrance() {
        reelAnim.reset();
        haloAnim.reset();
    }

    function startEntrance() {
        reelAnim.start();
        haloAnim.start();
    }

    onIsOpenChanged: {
        if (isOpen) {
            MatusCavaService.retain();
            dataCanvas.requestPaint();
            resetEntrance();
            Qt.callLater(startEntrance);
        } else {
            MatusCavaService.release();
        }
    }

    Component.onCompleted: {
        if (isOpen) {
            MatusCavaService.retain();
            dataCanvas.requestPaint();
            Qt.callLater(startEntrance);
        }
    }

    Component.onDestruction: {
        if (isOpen)
            MatusCavaService.release();
    }

    Connections {
        function onCavaDataChanged() {
            if (root.isOpen)
                dataCanvas.requestPaint();
        }

        target: MatusCavaService
    }

    // Radial halo: spoke lengths rendered on GPU from a 1-pixel level texture
    Item {
        id: halo

        anchors.fill: parent

        FadeAnim {
            id: haloAnim

            target: halo
            delayBase: 300
        }

        Canvas {
            id: dataCanvas

            // Pre-allocated grey table avoids color allocations in onPaint
            readonly property var greys: {
                const g = new Array(256);
                for (let i = 0; i < 256; i++) {
                    const f = i / 255;
                    g[i] = Qt.rgba(f, f, f, 1);
                }
                return g;
            }

            width: root.binCount
            height: 1
            visible: false
            renderTarget: Canvas.FramebufferObject
            renderStrategy: Canvas.Cooperative

            onPaint: {
                const ctx = getContext("2d");
                const g = dataCanvas.greys;
                const src = root.isOpen ? MatusCavaService.cavaData : [];
                const n = src.length;
                if (n === 0) {
                    ctx.fillStyle = g[0];
                    ctx.fillRect(0, 0, width, 1);
                } else {
                    // Downsample cava bins into the halo's mirror-mapped bins
                    for (let i = 0; i < root.binCount; i++) {
                        const start = Math.floor(i * n / root.binCount);
                        const end = Math.min(n, Math.max(start + 1, Math.floor((i + 1) * n / root.binCount)));
                        let sum = 0;
                        for (let j = start; j < end; j++)
                            sum += src[j];
                        const level = Math.max(0, Math.min(1, sum / (end - start)));
                        ctx.fillStyle = g[(level * 255) | 0];
                        ctx.fillRect(i, 0, 1, 1);
                    }
                }
                dataTexSource.scheduleUpdate();
            }

            Component.onCompleted: requestPaint()
        }

        ShaderEffectSource {
            id: dataTexSource

            sourceItem: dataCanvas
            hideSource: true
            smooth: false
            live: false
        }

        ShaderEffect {
            property variant dataTex: dataTexSource
            property real itemWidth: width
            property real itemHeight: height
            property real innerRadius: root.rootRadius
            property real barWidth: root.barWidth
            property real stubLength: root.stubLength
            property real maxMagnitude: root.maxMagnitude
            property int spokeCount: root.spokeCount
            property int binCount: root.binCount
            property color spokeColor: Theming.primary

            anchors.fill: parent
            blending: true
            fragmentShader: Qt.resolvedUrl("../../../../../Shaders/qsb/spokehalo.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error)
                    MatusLogger.error("Dash", "Halo shader error: " + log);
            }
        }
    }

    // Disc assembly
    Item {
        id: rotator

        anchors.centerIn: parent
        width: root.discSize
        height: root.discSize

        PopAnim {
            id: reelAnim

            target: rotator
            delayBase: 200
        }

        RotationAnimation on rotation {
            running: true
            paused: !(root.isOpen && root.isPlaying)
            from: 0
            to: 360
            duration: MatusMotion.scaledMs(24000)
            loops: Animation.Infinite
        }

        // Base disc for fallback color
        MaterialShape {
            id: baseDisc

            anchors.fill: parent
            shape: MaterialShape.Shape.Circle
            color: Theming.secondaryContainer
        }

        // Full-disc cover art, circularly masked in a single shader pass
        Image {
            id: artImage

            anchors.fill: parent
            visible: false
            source: root.player ? root.player.trackArtUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            sourceSize.height: 256
        }

        // Static grab; re-grabbed whenever the art (re)loads
        ShaderEffectSource {
            id: artTexSource

            sourceItem: artImage
            smooth: true
            live: false
        }

        Connections {
            function onStatusChanged() {
                if (artImage.status === Image.Ready)
                    artTexSource.scheduleUpdate();
            }

            target: artImage
        }

        ShaderEffect {
            property variant artTex: artTexSource
            property real itemWidth: width
            property real itemHeight: height

            anchors.fill: parent
            visible: root.hasArt
            blending: true
            fragmentShader: Qt.resolvedUrl("../../../../../Shaders/qsb/discart.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error)
                    MatusLogger.error("Dash", "Disc art shader error: " + log);
            }
        }

        // Dark center surface/shadow
        Rectangle {
            anchors.centerIn: parent
            width: root.centerSurfaceSize
            height: width
            radius: width / 2
            color: Theming.shadow
            antialiasing: true
        }

        // Toothed hub: gear overlaying the center surface
        MaterialShape {
            anchors.centerIn: parent
            implicitSize: root.hubSize
            shape: MaterialShape.Shape.Cookie6Sided
            color: "transparent"
            strokeColor: Theming.primaryFixed // always bright
            strokeWidth: root.hubToothWidth
        }

        // Axle cap at the exact center
        Rectangle {
            anchors.centerIn: parent
            visible: root.hasArt
            width: root.axleSize
            height: width
            radius: width / 2
            color: "white" // always white cause Dark center is shadow/always black
        }
    }

    // Fallback glyph
    MatusIcon {
        anchors.centerIn: parent
        visible: !root.hasArt
        text: "music_off"
        color: "white" // always white cause Dark center is shadow/always black
        font.pixelSize: Theming.iconSizeLg
        opacity: Theming.opacityNearFull
    }
}
