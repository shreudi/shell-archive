pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Expressive wave-fill battery gauge: liquid wave level, splash on
// activation, bolt overlay while charging. The fill is a single fragment
// shader pass with a procedural rounded-rect clip. Pure prop-driven — no
// services.
Item {
    id: root

    // --- Public API ---
    property real percentage: 0
    property bool isCharging: false
    property color gaugeColor: "white"
    property bool active: false

    // --- Local State ---
    property real phase: 0
    property real splashAmplitude: 0
    readonly property real baseAmplitude: root.isCharging ? 3 * Theming.paddingMultiplier : Theming.paddingMultiplier
    readonly property real currentAmplitude: baseAmplitude + splashAmplitude

    implicitWidth: Math.round(46 * Theming.paddingMultiplier)
    implicitHeight: Math.round(76 * Theming.paddingMultiplier)

    onActiveChanged: if (active)
        splashAnim.restart()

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
        duration: 1500
        easing.type: Easing.OutQuad
    }

    // Battery nipple (cap) on top
    Rectangle {
        id: batteryCap

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.round(14 * Theming.paddingMultiplier)
        height: Math.round(6 * Theming.paddingMultiplier)
        radius: 2
        color: root.gaugeColor
    }

    // Battery body outline
    Rectangle {
        id: batteryBody

        anchors.top: batteryCap.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        radius: Theming.radius
        color: "transparent"
        border.color: root.gaugeColor
        border.width: 2

        // GPU wave fill clipped to the body interior's rounded rect
        ShaderEffect {
            property real itemWidth: width
            property real itemHeight: height
            property real fill: root.percentage / 100
            property real phase: root.phase
            property real amplitude: root.currentAmplitude
            property real radius: Math.max(0, Theming.radius - 2)
            property color colorWave: Theming.withAlpha(root.gaugeColor, 0.35)

            anchors.fill: parent
            anchors.margins: 2
            blending: true
            fragmentShader: Qt.resolvedUrl("../../../../../Shaders/qsb/wavegauge.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error)
                    MatusLogger.error("Pow", "WaveBatteryGauge shader error: " + log);
            }
        }

        // High-contrast bolt icon centered in body when charging
        MatusIcon {
            anchors.centerIn: parent
            visible: root.isCharging
            font.pixelSize: Theming.iconSizeLg
            font.weight: Theming.fontWeightBold
            text: "bolt"
            color: root.gaugeColor
        }
    }
}
