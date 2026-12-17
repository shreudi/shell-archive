pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

// Zero-FBO top/bottom edge fade for scrollable views on opaque shell surfaces.
// Hidden when shellSurfaceOpacity < 1.0 to avoid double-blending over translucent cards.
Item {
    id: root

    required property Flickable flickable
    property color fadeColor: Theming.shellSurface
    property real fadeRatio: 0.12

    anchors.fill: parent
    z: 10
    visible: Theming.shellSurfaceOpacity >= 0.999

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(root.height * root.fadeRatio)
        opacity: root.flickable.visibleArea.yPosition > 0.0 ? 1.0 : 0.0
        visible: opacity > 0.001
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.fadeColor
            }

            GradientStop {
                position: 1.0
                color: "transparent"
            }
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.SlowEffects
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(root.height * root.fadeRatio)
        opacity: (root.flickable.visibleArea.yPosition + root.flickable.visibleArea.heightRatio) < 0.999 ? 1.0 : 0.0
        visible: opacity > 0.001
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "transparent"
            }

            GradientStop {
                position: 1.0
                color: root.fadeColor
            }
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.SlowEffects
            }
        }
    }
}
