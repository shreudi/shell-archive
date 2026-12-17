pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations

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
    property int orientation: Qt.Vertical
    property bool fadeTop: true
    property bool fadeBottom: true
    property bool fadeLeft: true
    property bool fadeRight: true

    // --- Local State ---
    readonly property bool isHoriz: orientation === Qt.Horizontal

    // Not readonly so Behavior can animate between binding updates.
    property real startFadeOpacity: (root.view && root.view.fadeEnabled === false) ? 1.0 : ((isHoriz ? fadeLeft && view.visibleArea.xPosition > 0.0 : fadeTop && view.visibleArea.yPosition > 0.0) ? 0.0 : 1.0)
    property real endFadeOpacity: (root.view && root.view.fadeEnabled === false) ? 1.0 : ((isHoriz ? fadeRight && (view.visibleArea.xPosition + view.visibleArea.widthRatio) < 0.999 : fadeBottom && (view.visibleArea.yPosition + view.visibleArea.heightRatio) < 0.999) ? 0.0 : 1.0)

    // --- Bindings ---
    maskEnabled: true
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1.0

    maskSource: mask

    Rectangle {
        id: mask

        anchors.fill: parent
        visible: false
        layer.enabled: Boolean(root.view && root.view.visible && root.view.layer.enabled)
        gradient: Gradient {
            orientation: root.isHoriz ? Gradient.Horizontal : Gradient.Vertical

            GradientStop {
                position: 0.0
                color: Qt.rgba(0.0, 0.0, 0.0, root.startFadeOpacity)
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
                color: Qt.rgba(0.0, 0.0, 0.0, root.endFadeOpacity)
            }
        }
    }

    Behavior on startFadeOpacity {
        enabled: Boolean(root.view && root.view.fadeEnabled !== false)

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on endFadeOpacity {
        enabled: Boolean(root.view && root.view.fadeEnabled !== false)

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }
}
