pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// liquid level inside an M3 expressive shape: backdrop + live wave surface
// rendered in a single fragment shader pass, clipped by the shape silhouette
// texture. While `active` the surface undulates with an opening splash decay;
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

    width: implicitSize
    height: implicitSize

    onShapeChanged: if (visible)
        maskSource.scheduleUpdate()
    onImplicitSizeChanged: if (visible)
        maskSource.scheduleUpdate()
    onVisibleChanged: if (visible)
        maskSource.scheduleUpdate()

    onActiveChanged: if (active)
        splashAnim.restart()

    Component.onCompleted: if (visible)
        maskSource.scheduleUpdate()

    FrameAnimation {
        running: root.active
        onTriggered: root.phase += 0.05 * frameTime * 60
    }

    NumberAnimation {
        id: splashAnim

        target: root
        property: "splashAmplitude"
        from: 8 * Theming.paddingMultiplier
        to: 0
        duration: MatusMotion.scaledMs(1500)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveStandardDecel
    }

    // Shape silhouette rendered offscreen as the mask texture.
    MaterialShape {
        id: shapeMask

        visible: false
        layer.enabled: root.visible
        layer.smooth: true
        shape: root.shape
        implicitSize: root.implicitSize
    }

    // Static grab of the silhouette; only re-grabbed on shape/size change.
    ShaderEffectSource {
        id: maskSource

        sourceItem: shapeMask
        smooth: true
        live: false
    }

    // Single GPU pass: shape mask × (backdrop + wave fill).
    ShaderEffect {
        property variant maskTex: maskSource
        property real itemWidth: width
        property real itemHeight: height
        property real fill: root.clampedFill
        property real phase: root.phase
        property real amplitude: root.currentAmplitude
        property color colorWave: root.waveColor
        property color colorBackdrop: root.backdropColor

        anchors.fill: parent
        blending: true
        fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/liquidshape.frag.qsb")

        onStatusChanged: {
            if (status === ShaderEffect.Error)
                MatusLogger.error("Liq", "LiquidShape shader error: " + log)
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
                MatusColorAnim {
                    type: MatusAnim.FastEffects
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
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }
    }
}
