pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core

// Shared edge-fade mask for any Flickable-derived view (Flickable, ListView,
// GridView). Assign as the view's layer.effect and pass the view back-reference:
//   GridView {
//       layer.enabled: true
//       layer.effect: MatusFadeEffect { view: grid }
//   }
// The view must also keep clip: true (the FBO only clips what it renders).
MultiEffect {
    id: root

    // --- Public API ---
    required property var view

    property real fadeAmount: 0.15
    property bool fadeTop: true
    property bool fadeBottom: true

    // --- Local State ---
    // Not readonly so Behavior can animate between binding updates.
    property real topFadeOpacity: fadeTop && view.visibleArea.yPosition > 0.0 ? 0.0 : 1.0
    property real bottomFadeOpacity: fadeBottom && (view.visibleArea.yPosition + view.visibleArea.heightRatio) < 1.0 ? 0.0 : 1.0

    // --- Bindings ---
    maskEnabled: true
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1.0

    maskSource: mask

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
