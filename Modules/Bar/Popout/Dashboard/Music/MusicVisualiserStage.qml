pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Audio Visualiser Studio stage for Dashboard Music view:
// features an enlarged, full-fidelity rotating vinyl disc with spoke halo shader
// paired with reactive multi-band CAVA frequency spectrum bars below.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var player: null

    // --- Local State ---
    readonly property bool hasArt: root.player ? (root.player.trackArtUrl.length > 0) : false
    readonly property bool isPlaying: root.player ? root.player.isPlaying : false

    // --- Layout & Geometry ---
    readonly property int discSize: Math.round(180 * Theming.paddingMultiplier)
    readonly property int centerSurfaceSize: Math.round(discSize * 0.35)
    readonly property int ringGap: Math.round(3 * Theming.paddingMultiplier)
    readonly property real rootRadius: discSize / 2 + ringGap
    readonly property real maxMagnitude: Math.max(0, Math.min(discArea.width, discArea.height) / 2 - rootRadius - Math.round(4 * Theming.paddingMultiplier))
    readonly property int spokeCount: 56
    readonly property int binCount: spokeCount / 2
    readonly property int barWidth: Math.max(2, Math.round(3 * Theming.paddingMultiplier))
    readonly property int stubLength: Math.max(2, Math.round(3 * Theming.paddingMultiplier))

    // Hub and axle sizing
    readonly property int hubSize: Math.round(64 * Theming.paddingMultiplier)
    readonly property int hubToothWidth: Math.max(2, Math.round(5 * Theming.paddingMultiplier))
    readonly property int axleSize: Math.round(14 * Theming.paddingMultiplier)

    // Spectrum bars sizing
    readonly property int spectrumBarCount: 28
    readonly property int minBarHeight: Math.max(3, Math.round(4 * Theming.paddingMultiplier))
    readonly property real maxBarHeight: Math.round(68 * Theming.paddingMultiplier)

    // Downsampled Cava spectrum heights
    readonly property var spectrumHeights: {
        const data = MatusCavaService.cavaData;
        const count = root.spectrumBarCount;
        const minH = root.minBarHeight;
        const maxH = root.maxBarHeight;
        const dataLen = data.length;

        if (dataLen === 0 || !root.isOpen)
            return new Array(count).fill(minH);

        const heights = new Array(count);
        const binSize = dataLen / count;

        for (let i = 0; i < count; i++) {
            const start = Math.floor(i * binSize);
            const end = Math.min(dataLen, Math.max(start + 1, Math.floor((i + 1) * binSize)));
            let sum = 0;
            for (let j = start; j < end; j++)
                sum += data[j];
            const avg = sum / Math.max(1, end - start);
            const val = Math.min(1.0, Math.max(0, avg * 1.35));
            heights[i] = Math.max(minH, Math.round(val * maxH));
        }
        return heights;
    }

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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingSm
        spacing: Theming.spacingSm

        // Top area: Large Vinyl Disc & Spoke Halo
        Item {
            id: discArea

            Layout.fillWidth: true
            Layout.fillHeight: true

            // Spoke Halo
            Item {
                id: halo

                anchors.fill: parent

                FadeAnim {
                    id: haloAnim

                    target: halo
                    delayBase: 250
                }

                Canvas {
                    id: dataCanvas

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

            // Rotating Vinyl Disc
            Item {
                id: rotator

                anchors.centerIn: parent
                width: root.discSize
                height: root.discSize

                PopAnim {
                    id: reelAnim

                    target: rotator
                    delayBase: 150
                }

                RotationAnimation on rotation {
                    running: true
                    paused: !(root.isOpen && root.isPlaying)
                    from: 0
                    to: 360
                    duration: MatusMotion.scaledMs(24000)
                    loops: Animation.Infinite
                }

                MaterialShape {
                    id: baseDisc

                    anchors.fill: parent
                    shape: MaterialShape.Shape.Circle
                    color: Theming.secondaryContainer
                }

                Image {
                    id: artImage

                    anchors.fill: parent
                    visible: false
                    source: root.player ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    sourceSize.height: 384
                }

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

                // Dark center surface
                Rectangle {
                    anchors.centerIn: parent
                    width: root.centerSurfaceSize
                    height: width
                    radius: width / 2
                    color: Theming.shadow
                    antialiasing: true
                }

                // Toothed center gear hub
                MaterialShape {
                    anchors.centerIn: parent
                    implicitSize: root.hubSize
                    shape: MaterialShape.Shape.Cookie6Sided
                    color: "transparent"
                    strokeColor: Theming.primaryFixed
                    strokeWidth: root.hubToothWidth
                }

                // Axle cap at exact center
                Rectangle {
                    anchors.centerIn: parent
                    visible: root.hasArt
                    width: root.axleSize
                    height: width
                    radius: width / 2
                    color: "white"
                }
            }

            // Fallback icon
            MatusIcon {
                anchors.centerIn: parent
                visible: !root.hasArt
                text: "music_off"
                color: "white"
                font.pixelSize: Theming.iconSizeXXl
                opacity: Theming.opacityNearFull
            }
        }

        // Bottom area: Symmetrical CAVA Spectrum Bars
        Item {
            id: spectrumArea

            Layout.fillWidth: true
            Layout.preferredHeight: root.maxBarHeight + Math.round(12 * Theming.paddingMultiplier)

            transform: Translate {
                id: spectrumSlide
            }

            RevealAnim {
                target: spectrumArea
                trigger: root.isOpen
                slide: spectrumSlide
                vertical: true
                offset: Math.round(16 * Theming.paddingMultiplier)
                delayBase: 100
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Repeater {
                    model: root.spectrumBarCount

                    Item {
                        id: barSlot

                        required property int index

                        Layout.preferredWidth: Math.round(7 * Theming.paddingMultiplier)
                        Layout.preferredHeight: root.maxBarHeight
                        Layout.alignment: Qt.AlignVCenter

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: root.spectrumHeights[barSlot.index] ?? root.minBarHeight
                            radius: width / 2
                            color: {
                                const frac = barSlot.index / Math.max(1, root.spectrumBarCount - 1);
                                if (frac < 0.5)
                                    return Theming.mix(Theming.primary, Theming.secondary, frac * 2);
                                return Theming.mix(Theming.secondary, Theming.tertiary, (frac - 0.5) * 2);
                            }
                            opacity: MatusCavaService.isSilent ? 0.35 : 0.95

                            Behavior on height {
                                NumberAnimation {
                                    duration: 60
                                    easing.type: Easing.OutQuad
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
