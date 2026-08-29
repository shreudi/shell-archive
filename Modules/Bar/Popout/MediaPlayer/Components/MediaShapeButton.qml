// MediaShapeButton — shape-backed media control button for the MediaPlayer
// control bar. Uses MaterialShape as the background with the M3Shapes plugin's
// built-in morph. Color follows MatusConnectedButton: Theming.mix() blending.
// Shape inset from hit-box by Theming.spacing per side.
// ponytail: MediaShapeButton is simplified to skip/shuffle/repeat only.
import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property var shape: MaterialShape.Shape.Circle
    // When set, pressing the button morphs the shape to pressedShape and holds
    // it for pressedRevertInterval ms after release (skip and repeat/shuffle buttons).
    property var pressedShape: null
    property string iconName: ""
    property real buttonSize: 60 * Theming.paddingMultiplier
    property real iconSize: Theming.iconSizeMd
    property bool active: false
    property bool clickable: true
    property real pressedScale: 1.0
    // Revert delay after release. Skips use 400 (default), repeat/shuffle use 200.
    property int pressedRevertInterval: 400
    // Morph duration. Skips use 350 (default), repeat/shuffle use 200.
    property int morphDuration: 350
    property int scaleDuration: 150

    // --- Local State ---
    // Stays true for pressedRevertInterval ms after release
    property bool showPressed: false
    // Drives color logic: true while active OR while pressed with a pressedShape
    readonly property bool visualActive: root.active || (root.showPressed && root.pressedShape !== null)
    readonly property var effectiveShape: (root.showPressed && root.pressedShape !== null) ? root.pressedShape : root.shape

    signal clicked

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: buttonSize
    height: buttonSize
    transformOrigin: Item.Center
    scale: root.showPressed ? root.pressedScale : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: root.scaleDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    // Keeps showPressed alive after mouse release
    Timer {
        id: pressedRevertTimer

        interval: root.pressedRevertInterval
        onTriggered: root.showPressed = false
    }

    // Background shape — analytic AA needs no multisampling; the layer exists
    // only because the ripple's MultiEffect uses this item as maskSource, which
    // Qt requires to be a flattened (layer-enabled) texture.
    MaterialShape {
        id: shapeBg

        layer.enabled: true
        layer.smooth: true

        anchors.centerIn: parent
        implicitSize: root.buttonSize - 2 * Theming.spacing
        shape: root.effectiveShape
        transformOrigin: Item.Center
        color: {
            if (root.visualActive) {
                if (root.clickable && ma.containsPress)
                    return Theming.mix(Theming.primary, Theming.primaryOn, 0.7);
                if (root.clickable && ma.containsMouse)
                    return Theming.mix(Theming.primary, Theming.primaryOn, 0.87);
                return Theming.primary;
            } else {
                if (root.clickable && ma.containsPress)
                    return Theming.mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.54);
                if (root.clickable && ma.containsMouse)
                    return Theming.mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.9);
                return Theming.secondaryContainer;
            }
        }
        // Morph timing — plugin-native override of the 350ms default
        animationDuration: root.morphDuration
        animationEasing.type: Easing.BezierSpline
        animationEasing.bezierCurve: Theming.motionCurveFastSpatial

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: shapeBg
        rippleColor: root.visualActive ? Theming.primaryOn : Theming.secondaryContainerOn
        z: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shapeBg
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }
    }

    MatusIcon {
        width: parent.width
        height: parent.height
        text: root.iconName
        color: root.visualActive ? Theming.primaryOn : Theming.secondaryContainerOn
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
                    root.showPressed = true;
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
            if (root.clickable)
                root.clicked();
        }
    }
}
