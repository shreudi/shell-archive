// MediaShapeButton — shape-backed media control button for the MediaPlayer
// control bar. Uses MaterialShape as the background with ShapeCanvas's built-in
// morph. Color follows MatusConnectedButton: _mix() blending.
// Shape inset from hit-box by Theming.spacing per side.

import QtQuick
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
    property real buttonSize: 44 * Theming.paddingMultiplier
    property real iconSize: Theming.iconSizeMd
    property bool active: false
    property bool clickable: true
    // Scale target when pressed. Skip buttons use 1.0 (default), repeat/shuffle use 1.15.
    property real pressedScale: 1.0
    // Revert delay after release. Skips use 400 (default), repeat/shuffle use 200.
    property int pressedRevertInterval: 400
    // Morph duration. Skips/play use 350 (default), repeat/shuffle use 200.
    property int morphDuration: 350
    // Scale transition duration.
    property int scaleDuration: 150
    // Enables play-specific transitions (spinning from paused to play, delay morph on pause).
    property bool playTransition: false

    // _showPressed stays true for pressedRevertInterval ms after release.
    property bool _showPressed: false
    // _visualActive drives color logic: true while active OR while pressed.
    readonly property bool _visualActive: root.active || (root._showPressed && root.pressedShape !== null)
    // _effectiveShape handles the active morph shape.
    readonly property var _effectiveShape: {
        if (root.playTransition)
            return root._playTransitionShape;
        return (root._showPressed && root.pressedShape !== null) ? root.pressedShape : root.shape;
    }

    // Play-specific transition shape state.
    property var _playTransitionShape: MaterialShape.Shape.Square

    signal clicked

    // --- Helpers --------------------------------------------------------------

    function _mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    // --- Signal Handlers ------------------------------------------------------

    onActiveChanged: {
        if (root.playTransition) {
            if (root.active) {
                playToPauseAnim.stop();
                pauseToPlayRotAnim.to = shapeBg.rotation + 180;
                pauseToPlayAnim.start();
            } else {
                pauseToPlayAnim.stop();
                playToPauseRotAnim.to = shapeBg.rotation + 180;
                playToPauseAnim.start();
            }
        }
    }

    Component.onCompleted: {
        if (root.playTransition) {
            _playTransitionShape = root.active ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Square;
        }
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

    // --- Animations for play transition ---------------------------------------

    ParallelAnimation {
        id: playToPauseAnim

        onFinished: {
            shapeBg.rotation = shapeBg.rotation % 360;
        }

        // Morph to Square immediately
        ScriptAction {
            script: {
                root._playTransitionShape = MaterialShape.Shape.Square;
            }
        }

        // Spin SoftBurst clockwise by 180 degrees
        NumberAnimation {
            id: playToPauseRotAnim

            target: shapeBg
            property: "rotation"
            duration: 250
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    ParallelAnimation {
        id: pauseToPlayAnim

        onFinished: {
            shapeBg.rotation = shapeBg.rotation % 360;
        }

        // Morph to SoftBurst immediately
        ScriptAction {
            script: {
                root._playTransitionShape = MaterialShape.Shape.SoftBurst;
            }
        }

        // Spin and morph simultaneously
        NumberAnimation {
            id: pauseToPlayRotAnim

            target: shapeBg
            property: "rotation"
            duration: 350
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

        anchors.fill: parent
        rippleColor: root._visualActive ? Theming.primaryOn : Theming.secondaryContainerOn
        z: 1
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
                ripple.triggerRipple(mouse.x, mouse.y);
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
