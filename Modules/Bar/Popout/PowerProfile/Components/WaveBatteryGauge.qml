pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Core
import qs.Components.Visual

// Expressive wave-fill battery gauge: liquid wave level, splash on
// activation, bolt overlay while charging. Pure prop-driven — no services.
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

    function updatePath() {
        var w = width;
        var h = height - Math.round(6 * Theming.paddingMultiplier); // Exclude nipple height
        var pct = root.percentage / 100;
        var yMid = h * (1 - pct);
        var amp = currentAmplitude;
        var wavelength = w;
        var ph = phase;
        var d = "M 0 " + h;
        d += " L 0 " + (yMid + amp * Math.sin(ph));
        var segments = 16;
        for (let i = 1; i <= segments; i++) {
            let x = (i / segments) * w;
            let angle = (x / wavelength) * 2 * Math.PI + ph;
            let y = yMid + amp * Math.sin(angle);
            d += " L " + x + " " + y;
        }
        d += " L " + w + " " + h;
        d += " Z";
        waveSvgPath.path = d;
    }

    implicitWidth: Math.round(46 * Theming.paddingMultiplier)
    implicitHeight: Math.round(76 * Theming.paddingMultiplier)

    onActiveChanged: if (active)
        splashAnim.restart()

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
            root.updatePath();
        }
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

        Rectangle {
            id: waveMask

            width: batteryBody.width - 4
            height: batteryBody.height - 4
            radius: Math.max(0, Theming.radius - 2)
            visible: false
            layer.enabled: true
            layer.smooth: true
        }

        // Masked wave fill
        Item {
            anchors.fill: parent
            anchors.margins: 2
            clip: true
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: waveMask
                maskSpreadAtMin: 1
                maskThresholdMin: 0.5
            }

            Shape {
                anchors.fill: parent
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 0
                    strokeColor: "transparent"
                    fillColor: Theming.withAlpha(root.gaugeColor, 0.35)

                    PathSvg {
                        id: waveSvgPath

                        path: "M 0 0 Z"
                    }
                }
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
