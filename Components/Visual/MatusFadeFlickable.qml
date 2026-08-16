pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core

// Vertical scrollable Flickable with top and bottom edge-fading masks.
// Self-masking: layer.enabled is permanently true to feed the MultiEffect mask.
Flickable {
    id: root

    // --- Public API ---
    property real fadeAmount: 0.15

    // --- Local State ---
    // Not readonly so Behavior can animate between binding updates.
    property real topFadeOpacity: fadeActive(true) ? 0.0 : 1.0
    property real bottomFadeOpacity: fadeActive(false) ? 0.0 : 1.0

    // --- Functions ---
    function fadeActive(isTop: bool): bool {
        if (isTop) {
            return visibleArea.yPosition > 0.0;
        }
        return (visibleArea.yPosition + visibleArea.heightRatio) < 1.0;
    }

    // --- Bindings ---
    flickableDirection: Flickable.VerticalFlick
    clip: true
    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0

        Rectangle {
            id: mask

            anchors.fill: parent
            visible: false
            layer.enabled: true
            gradient: Gradient {
                orientation: Gradient.Vertical

                GradientStop {
                    position: 0.0
                    color: Qt.rgba(0.0, 0.0, 0.0, root.topFadeOpacity)
                }

                GradientStop {
                    position: root.fadeAmount
                    color: Qt.rgba(0.0, 0.0, 0.0, 1.0)
                }

                GradientStop {
                    position: 1.0 - root.fadeAmount
                    color: Qt.rgba(0.0, 0.0, 0.0, 1.0)
                }

                GradientStop {
                    position: 1.0
                    color: Qt.rgba(0.0, 0.0, 0.0, root.bottomFadeOpacity)
                }
            }
        }
    }

    Behavior on topFadeOpacity {
        NumberAnimation {
            duration: Theming.motionDurationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveSlowEffects
        }
    }

    Behavior on bottomFadeOpacity {
        NumberAnimation {
            duration: Theming.motionDurationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveSlowEffects
        }
    }
}
