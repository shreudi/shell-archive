pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Compact pill button for notification group controls
Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property string text: ""
    property bool rotated: false
    property color baseColor: Theming.secondaryContainer
    property color contentColor: Theming.surfaceOn
    property real buttonHeight: Math.round(28 * Theming.paddingMultiplier)
    readonly property real pressedRadius: Math.round(4 * Theming.radiusMultiplier)
    readonly property alias hovered: ma.containsMouse

    signal clicked

    implicitHeight: root.buttonHeight
    implicitWidth: contentRow.implicitWidth + Theming.spacingLg
    // Pill at rest, squishes to a rounded rect on press (M3 state-layer shape morph)
    radius: ma.containsPress ? root.pressedRadius : height / 2
    color: Theming.withAlpha(root.baseColor, ma.containsMouse ? 0.45 : 0.2)

    Behavior on radius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: MatusMotion.durationFastEffects
        }
    }

    // Width morphs when the label changes (e.g. "Show less" <-> "+ N more")
    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm

        MatusIcon {
            visible: root.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.iconName
            font.pixelSize: Theming.iconSizeSm
            color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
            rotation: root.rotated ? 180 : 0

            Behavior on rotation {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastSpatial
                }
            }
        }

        Text {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmaller
            font.variableAxes: Theming.fontAxesMedium
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        rippleColor: root.contentColor
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }
}
