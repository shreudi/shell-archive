pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

// liquid level inside an M3 expressive shape: a tinted
// backdrop plus a live wave surface, masked by the shape silhouette via
// MultiEffect (same mask stack as MediaShapeButton). While `active` the
// surface undulates with an opening splash decay (WaveBatteryGauge pattern);
// idle renders a static level. The glyph is dual-toned like the battery
// percentage text: the submerged portion uses the fill's on-color, with the
// split tracking the live liquid level.
Item {
    id: root

    // --- Public API ---
    property real implicitSize: Math.round(48 * Theming.paddingMultiplier)
    property real fillLevel: 0
    property int shape: MaterialShape.Shape.Gem
    property string iconName: ""
    property color accent: Theming.primary
    property color accentOn: Theming.primaryOn
    property color waveColor: accent
    property color backdropColor: Theming.withAlpha(accent, 0.15)
    property bool active: false

    // --- Local State ---
    property real phase: 0
    property real splashAmplitude: 0
    readonly property real clampedFill: Math.max(0, Math.min(1, root.fillLevel))
    readonly property real baseAmplitude: Theming.paddingMultiplier
    readonly property real currentAmplitude: baseAmplitude + splashAmplitude

    function updateWave() {
        var w = width;
        var h = height;
        var yMid = h * (1 - root.clampedFill);
        var amp = root.currentAmplitude;
        var ph = root.phase;
        var d = "M 0 " + h;
        d += " L 0 " + (yMid + amp * Math.sin(ph));
        var segments = 16;
        for (let i = 1; i <= segments; i++) {
            let x = (i / segments) * w;
            let angle = (x / w) * 2 * Math.PI + ph;
            d += " L " + x + " " + (yMid + amp * Math.sin(angle));
        }
        d += " L " + w + " " + h;
        d += " Z";
        waveSvgPath.path = d;
    }

    width: implicitSize
    height: implicitSize

    onActiveChanged: if (active)
        splashAnim.restart()

    onFillLevelChanged: updateWave()

    onWidthChanged: updateWave()

    onHeightChanged: updateWave()

    Component.onCompleted: updateWave()

    NumberAnimation {
        id: splashAnim

        target: root
        property: "splashAmplitude"
        from: 8 * Theming.paddingMultiplier
        to: 0
        duration: 1500
        easing.type: Easing.OutQuad
    }

    FrameAnimation {
        running: root.active
        onTriggered: {
            root.phase += 0.05 * frameTime * 60;
            root.updateWave();
        }
    }

    // Shape silhouette rendered offscreen as the mask texture.
    MaterialShape {
        id: shapeMask

        visible: false
        layer.enabled: true
        layer.smooth: true
        shape: root.shape
        implicitSize: root.implicitSize
    }

    // Tinted backdrop + live wave, clipped to the shape by the mask effect.
    Item {
        anchors.fill: parent
        clip: true
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shapeMask
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }

        Rectangle {
            anchors.fill: parent
            color: root.backdropColor
        }

        // Undulating liquid surface, filled down to the bottom edge.
        Shape {
            anchors.fill: parent
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: true
            layer.smooth: true

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: root.waveColor

                PathSvg {
                    id: waveSvgPath

                    path: "M 0 " + root.height + " L " + root.width + " " + root.height + " Z"
                }
            }
        }
    }

    // Centered metric glyph — dual-tone like the battery percentage text: the
    // submerged portion uses the fill's on-color, the rest keeps the accent,
    // so the glyph reads at any level. The split clips at the mean liquid
    // level (the wave surface oscillates around it).
    Item {
        id: glyph

        anchors.fill: parent

        MatusIcon {
            anchors.fill: parent
            text: root.iconName
            fill: 1
            color: root.accent
            font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.42)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        // Liquid-covered copy, clipped exactly at the liquid surface
        Item {
            id: liquidClip

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true
            height: glyph.height * root.clampedFill

            MatusIcon {
                // Full-size copy pinned to the clip's bottom edge so the
                // submerged (lower) portion of the glyph shows through.
                y: liquidClip.height - glyph.height
                width: glyph.width
                height: glyph.height
                text: root.iconName
                fill: 1
                color: root.accentOn
                font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.42)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }
        }
    }
}
