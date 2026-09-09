pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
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
    property var levels: []

    // --- Layout & Geometry ---
    readonly property int discSize: Math.round(126 * Theming.paddingMultiplier)

    // Size for the darkened center surface recess
    readonly property int centerSurfaceSize: Math.round(discSize * 0.35)

    readonly property int ringGap: Math.round(2 * Theming.paddingMultiplier)
    readonly property real rootRadius: discSize / 2 + ringGap
    readonly property real maxMagnitude: Math.max(0, Math.min(width, height) / 2 - rootRadius - Math.round(4 * Theming.paddingMultiplier))
    readonly property int spokeCount: 56
    readonly property int barWidth: Math.max(2, Math.round(3 * Theming.paddingMultiplier))
    readonly property int stubLength: Math.max(2, Math.round(3 * Theming.paddingMultiplier))

    // Hub and axle sizing
    readonly property int hubSize: Math.round(48 * Theming.paddingMultiplier)
    readonly property int hubToothWidth: Math.max(2, Math.round(4 * Theming.paddingMultiplier))
    readonly property int axleSize: Math.round(10 * Theming.paddingMultiplier)

    // --- Functions ---
    function updateLevels() {
        const src = MatusCavaService.cavaData;
        if (src.length === 0) {
            levels = [];
            return;
        }
        const unique = spokeCount / 2;
        const out = [];
        for (let i = 0; i < unique; i++) {
            const start = Math.floor(i * src.length / unique);
            if (start >= src.length) {
                out.push(0);
                continue;
            }
            const end = Math.min(src.length, Math.max(start + 1, Math.floor((i + 1) * src.length / unique)));
            let sum = 0;
            for (let j = start; j < end; j++)
                sum += src[j];
            out.push(sum / (end - start));
        }
        levels = out;
    }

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
            updateLevels();
            resetEntrance();
            Qt.callLater(startEntrance);
        } else {
            MatusCavaService.release();
        }
    }

    Component.onCompleted: {
        if (isOpen) {
            MatusCavaService.retain();
            updateLevels();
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
                root.updateLevels();
        }

        target: MatusCavaService
    }

    // Radial halo
    Item {
        id: halo

        anchors.fill: parent

        FadeAnim {
            id: haloAnim

            target: halo
            delayBase: 300
        }

        Repeater {
            model: root.spokeCount

            delegate: Item {
                id: spoke

                required property int index

                // Mirror mapping folds each spoke onto its left/right twin's bin
                readonly property real value: root.levels.length > 0 ? root.levels[Math.min(spoke.index, root.spokeCount - 1 - spoke.index)] || 0 : 0

                anchors.fill: parent
                rotation: spoke.index * 360 / root.spokeCount

                Rectangle {
                    id: spokeBar

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height / 2 - root.rootRadius - height
                    width: root.barWidth
                    height: root.stubLength + spoke.value * root.maxMagnitude
                    radius: width / 2
                    color: Theming.primary
                    antialiasing: true
                }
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

        // Full-size mask for the album art
        MaterialShape {
            id: discMask

            anchors.fill: parent
            visible: false
            layer.enabled: true
            shape: MaterialShape.Shape.Circle
            color: "white"
        }

        // Full-disc cover art
        Item {
            id: artLayer

            anchors.fill: parent
            visible: root.hasArt
            layer.enabled: root.hasArt
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: discMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            Image {
                anchors.fill: parent
                source: root.player ? root.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.height: 256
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
