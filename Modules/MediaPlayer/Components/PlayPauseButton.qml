// PlayPauseButton — dedicated play/pause button for the MediaPlayer control bar.
// Morphs between Square (paused, size 65) and SoftBurst (playing, size 100)
// with a 180-degree rotation leap on state changes.
// ponytail: PlayPauseButton simplifies media control button states into a dedicated size/shape animation.

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Properties -----------------------------------------------------------

    property bool isPlaying: false
    property bool clickable: true
    property real paddingMultiplier: Theming.paddingMultiplier

    // Base button dimensions: 65 when paused, 100 when playing
    property real buttonSize: (root.isPlaying ? 100 : 65) * root.paddingMultiplier
    property real animSize: root.buttonSize

    // Dynamic icon size: XLg (24px) when playing, Lg (22px) when paused
    property real iconSize: root.isPlaying ? Theming.iconSizeXLg : Theming.iconSizeLg
    property real animIconSize: root.iconSize

    // Morph target shape
    readonly property var _effectiveShape: root._playTransitionShape

    // Play-specific transition shape state
    property var _playTransitionShape: MaterialShape.Shape.Square

    // --- Signals --------------------------------------------------------------

    signal clicked

    // --- Helpers --------------------------------------------------------------

    function _mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    // --- Signal Handlers ------------------------------------------------------

    onIsPlayingChanged: {
        if (root.isPlaying) {
            playToPauseAnim.stop();
            pauseToPlayRotAnim.to = shapeBg.rotation + 180;
            pauseToPlayAnim.start();
        } else {
            pauseToPlayAnim.stop();
            playToPauseRotAnim.to = shapeBg.rotation + 180;
            playToPauseAnim.start();
        }
    }

    Component.onCompleted: {
        root._playTransitionShape = root.isPlaying ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Square;
    }

    // --- Dimensions & Layout --------------------------------------------------

    implicitWidth: animSize
    implicitHeight: animSize
    width: animSize
    height: animSize
    transformOrigin: Item.Center

    // --- Behaviors ------------------------------------------------------------

    Behavior on animSize {
        NumberAnimation {
            duration: 350
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Behavior on animIconSize {
        NumberAnimation {
            duration: 350
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    // --- Animations for play/pause morph --------------------------------------

    ParallelAnimation {
        id: playToPauseAnim

        onFinished: {
            shapeBg.rotation = shapeBg.rotation % 360;
        }

        ScriptAction {
            script: {
                root._playTransitionShape = MaterialShape.Shape.Square;
            }
        }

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

        ScriptAction {
            script: {
                root._playTransitionShape = MaterialShape.Shape.SoftBurst;
            }
        }

        NumberAnimation {
            id: pauseToPlayRotAnim

            target: shapeBg
            property: "rotation"
            duration: 350
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    // --- Background shape -----------------------------------------------------

    MaterialShape {
        id: shapeBg

        anchors.centerIn: parent
        implicitSize: root.animSize - 2 * Theming.spacing
        shape: root._effectiveShape
        transformOrigin: Item.Center
        color: {
            if (root.isPlaying) {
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
            duration: 350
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
        rippleColor: root.isPlaying ? Theming.primaryOn : Theming.secondaryContainerOn
        z: 1
    }

    // --- Icon -----------------------------------------------------------------

    MatusIcon {
        width: parent.width
        height: parent.height
        text: root.isPlaying ? "pause" : "play_arrow"
        color: root.isPlaying ? Theming.primaryOn : Theming.secondaryContainerOn
        font.pixelSize: root.animIconSize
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
            } else {
                mouse.accepted = false;
            }
        }
        onClicked: {
            if (root.clickable) {
                root.clicked();
            }
        }
    }
}
