// MediaShapeButton — shape-backed media control button for the MediaPlayer
// control bar. Uses MaterialShape as the background with ShapeCanvas's built-in
// morph. Color follows MatusConnectedButton: _mix() blending.
// Shape inset from hit-box by Theming.spacing per side.
// ponytail: MediaShapeButton is simplified to skip/shuffle/repeat only.

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Properties -----------------------------------------------------------

    property var shape: MaterialShape.Shape.Circle
    // When set, pressing the button morphs the shape to pressedShape and holds
    // it for pressedRevertInterval ms after release (skip and repeat/shuffle buttons).
    property var pressedShape: null
    property string iconName: ""
    property real buttonSize: 60 * Theming.paddingMultiplier
    property real iconSize: Theming.iconSizeMd
    property bool active: false
    property bool clickable: true
    // Scale target when pressed. Skip buttons use 1.0 (default), repeat/shuffle use 1.15.
    property real pressedScale: 1.0
    // Revert delay after release. Skips use 400 (default), repeat/shuffle use 200.
    property int pressedRevertInterval: 400
    // Morph duration. Skips use 350 (default), repeat/shuffle use 200.
    property int morphDuration: 350
    // Scale transition duration.
    property int scaleDuration: 150

    // _showPressed stays true for pressedRevertInterval ms after release.
    property bool _showPressed: false
    // _visualActive drives color logic: true while active OR while pressed.
    readonly property bool _visualActive: root.active || (root._showPressed && root.pressedShape !== null)
    // _effectiveShape handles the active morph shape.
    readonly property var _effectiveShape: (root._showPressed && root.pressedShape !== null) ? root.pressedShape : root.shape

    signal clicked

    // --- Helpers --------------------------------------------------------------

    function _mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    // --- Dimensions & Scale ---------------------------------------------------

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: buttonSize
    height: buttonSize
    transformOrigin: Item.Center
    scale: root._showPressed ? root.pressedScale : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: root.scaleDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    // --- Timers ---------------------------------------------------------------

    // Keeps _showPressed alive after mouse release.
    Timer {
        id: pressedRevertTimer

        interval: root.pressedRevertInterval
        onTriggered: root._showPressed = false
    }

    // --- Background shape -----------------------------------------------------

    MaterialShape {
        id: shapeBg

        // 1. Tell the Scene Graph to smooth the texture interpolation
        antialiasing: true
        smooth: true

        // 2. Force high-quality multi-sampled rendering.
        // This renders the shape into a pristine off-screen buffer
        // before rotating/scaling it, completely eliminating jagged straight edges.
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

        anchors.centerIn: parent
        implicitSize: root.buttonSize - 2 * Theming.spacing
        shape: root._effectiveShape
        transformOrigin: Item.Center
        color: {
            if (root._visualActive) {
                if (root.clickable && ma.containsPress)
                    return root._mix(Theming.primary, Theming.primaryOn, 0.7);
                if (root.clickable && ma.containsMouse)
                    return root._mix(Theming.primary, Theming.primaryOn, 0.87);
                return Theming.primary;
            } else {
                if (root.clickable && ma.containsPress)
                    return root._mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.54);
                if (root.clickable && ma.containsMouse)
                    return root._mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.9);
                return Theming.secondaryContainer;
            }
        }
        animation: NumberAnimation {
            duration: root.morphDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // --- Ripple ---------------------------------------------------------------

    MatusRipple {
        id: ripple

        anchors.fill: shapeBg
        rippleColor: root._visualActive ? Theming.primaryOn : Theming.secondaryContainerOn
        z: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shapeBg
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }
    }

    // --- Icon -----------------------------------------------------------------

    MatusIcon {
        width: parent.width
        height: parent.height
        text: root.iconName
        color: root._visualActive ? Theming.primaryOn : Theming.secondaryContainerOn
        font.pixelSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        z: 2

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // --- Mouse area -----------------------------------------------------------

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: function (mouse) {
            if (root.clickable) {
                var mapped = ma.mapToItem(ripple, mouse.x, mouse.y);
                ripple.triggerRipple(mapped.x, mapped.y);
                if (root.pressedShape !== null) {
                    root._showPressed = true;
                    pressedRevertTimer.stop();
                }
            } else {
                mouse.accepted = false;
            }
        }
        onReleased: {
            if (root.pressedShape !== null)
                pressedRevertTimer.restart();
        }
        onCanceled: {
            if (root.pressedShape !== null)
                pressedRevertTimer.restart();
        }
        onClicked: {
            if (root.clickable) {
                root.clicked();
            }
        }
    }
}
