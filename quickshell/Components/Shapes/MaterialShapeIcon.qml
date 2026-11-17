pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// MaterialShapeIcon — Material 3 Expressive Spinning & Morphing Shape Icon
MaterialShape {
    id: root

    // --- Public API ---
    property string iconName: ""
    property real iconSize: Math.round(20 * Theming.fontSizeMultiplier)
    property real iconFill: 1.0
    property real padding: Math.round(8 * Theming.paddingMultiplier)

    property bool active: false
    property color containerColor: active ? activeContainerColor : inactiveContainerColor
    property color activeContainerColor: Theming.primaryContainer
    property color inactiveContainerColor: Theming.surfaceContainerHighest

    property color iconColor: active ? activeIconColor : inactiveIconColor
    property color activeIconColor: Theming.primaryContainerOn
    property color inactiveIconColor: Theming.surfaceOn

    property int restShape: MaterialShape.Shape.Cookie9Sided
    property int morphShape: MaterialShape.Shape.SoftBurst
    property bool cyclingEnabled: false
    property int currentShapeIndex: 0
    property var cycleShapes: [MaterialShape.Shape.Circle, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Bun]

    property real spinVelocity: 720
    property bool smoothRotation: true
    property bool leapOnHover: false
    property bool leapOnActive: false

    // Target rotation accumulated via continuous rotation or advanceShape()
    property real targetRotation: 0

    // Spring leap state
    property real leapRotation: 0
    property bool springSettled: true

    // Underdamped spring constants
    readonly property real stiffness: 180
    readonly property real dampingRatio: 0.99
    readonly property real visibilityThreshold: 0.005
    readonly property real leapStartAngle: -35
    readonly property real springWn: Math.sqrt(stiffness)
    readonly property real springWd: springWn * Math.sqrt(1 - dampingRatio * dampingRatio)
    readonly property real springZa: dampingRatio * springWn
    readonly property real springR: springZa / springWd
    readonly property real springDuration: Math.log(visibilityThreshold * Math.sqrt(1 - dampingRatio * dampingRatio)) / (-springZa)

    // Advance to the next shape in cycleShapes and spin by one division
    function advanceShape() {
        cyclingEnabled = true
        currentShapeIndex = (currentShapeIndex + 1) % cycleShapes.length
        targetRotation += (360 / cycleShapes.length)
    }

    // Trigger an underdamped spring leap
    function triggerLeap() {
        if (!springSettled)
            return
        leapRotation = leapStartAngle
        springSettled = false
        springClock.restart()
    }

    onActiveChanged: {
        if (active && leapOnActive)
            triggerLeap()
    }

    shape: cyclingEnabled ? cycleShapes[currentShapeIndex] : (active ? morphShape : restShape)
    color: containerColor
    implicitSize: iconSize + padding * 2
    implicitWidth: implicitSize
    implicitHeight: implicitSize
    transformOrigin: Item.Center
    rotation: targetRotation + leapRotation

    ElapsedTimer {
        id: springClock
    }

    FrameAnimation {
        running: !root.springSettled
        onTriggered: {
            const t = springClock.elapsed()
            if (t >= root.springDuration) {
                root.leapRotation = 0
                root.springSettled = true
                return
            }
            const decay = Math.exp(-root.springZa * t)
            const pos = 1 - decay * (Math.cos(root.springWd * t) + root.springR * Math.sin(root.springWd * t))
            root.leapRotation = root.leapStartAngle * (1 - pos)
        }
    }

    Behavior on targetRotation {
        enabled: root.smoothRotation && root.springSettled

        SmoothedAnimation {
            velocity: root.spinVelocity
        }
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Counter-rotating glyph container: cancels the shape's rotation exactly
    // around the centre so the icon glyph stays upright at all angles.
    Item {
        id: glyphHolder

        anchors.fill: parent
        transform: Rotation {
            origin.x: glyphHolder.width / 2
            origin.y: glyphHolder.height / 2
            angle: -root.rotation
        }

        MatusIcon {
            id: symbol

            anchors.centerIn: parent
            text: root.iconName
            font.pixelSize: root.iconSize
            color: root.iconColor
            fill: root.iconFill

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on fill {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    // Optional hover leap detector
    MouseArea {
        anchors.fill: parent
        enabled: root.leapOnHover
        hoverEnabled: root.leapOnHover
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            if (root.leapOnHover)
                root.triggerLeap()
        }
    }
}
