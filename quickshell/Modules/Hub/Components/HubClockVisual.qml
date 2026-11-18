pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

// HubClockVisual — Miniature CookieClock visualizer for the Background Widgets card.
// Renders live M3 cookie dial with reactive hour/minute hands using MatusTime.
Item {
    id: root

    // --- Public API ---
    property color dialColor: Theming.withAlpha(Theming.tertiaryContainer, 0.8)
    property color handColor: Theming.tertiary
    property color onHandColor: Theming.tertiaryContainerOn

    // --- Local State ---
    readonly property int hourVal: MatusTime.hours % 12
    readonly property int minuteVal: MatusTime.minutes
    readonly property real hourAngle: -90 + (360 / 12) * (root.hourVal + root.minuteVal / 60)
    readonly property real minuteAngle: -90 + (360 / 60) * root.minuteVal

    // --- Bindings ---
    implicitWidth: Math.round(110 * Theming.spacingMultiplier)
    implicitHeight: Math.round(110 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Outer cookie background shape
    MaterialShape {
        id: cookieDial

        anchors.fill: parent
        anchors.margins: Math.round(4 * Theming.paddingMultiplier)
        shape: MaterialShape.Shape.Cookie12Sided
        color: root.dialColor
    }

    // Dial face indicators (12, 3, 6, 9 o'clock dots)
    Item {
        anchors.fill: cookieDial

        Repeater {
            model: [0, 90, 180, 270]

            delegate: Item {
                required property int modelData

                anchors.fill: parent
                rotation: modelData

                Rectangle {
                    x: Math.round(parent.width / 2 - width / 2)
                    y: Math.round(12 * Theming.paddingMultiplier)
                    width: Math.round(4 * Theming.spacingMultiplier)
                    height: width
                    radius: width / 2
                    color: Theming.withAlpha(root.onHandColor, 0.4)
                }
            }
        }
    }

    // Hour Hand
    Item {
        anchors.fill: parent
        rotation: root.hourAngle

        Behavior on rotation {
            RotationAnimation {
                direction: RotationAnimation.Clockwise
                duration: MatusMotion.durationMedium2
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveEmphasized
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(parent.width / 2)
            width: Math.round(28 * Theming.spacingMultiplier)
            height: Math.round(6 * Theming.spacingMultiplier)
            radius: height / 2
            color: root.handColor
        }
    }

    // Minute Hand
    Item {
        anchors.fill: parent
        rotation: root.minuteAngle

        Behavior on rotation {
            RotationAnimation {
                direction: RotationAnimation.Clockwise
                duration: MatusMotion.durationMedium2
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveEmphasized
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(parent.width / 2)
            width: Math.round(38 * Theming.spacingMultiplier)
            height: Math.round(4 * Theming.spacingMultiplier)
            radius: height / 2
            color: root.onHandColor
        }
    }

    // Center pivot dot
    Rectangle {
        anchors.centerIn: parent
        width: Math.round(8 * Theming.spacingMultiplier)
        height: width
        radius: width / 2
        color: root.handColor
    }
}
