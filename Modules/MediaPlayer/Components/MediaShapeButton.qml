// MediaShapeButton — shape-backed media control button for the MediaPlayer
// control bar. Uses MaterialShape as the background (enabling shape morphing
// later by simply flipping `shape`). Off state: secondaryContainer fill.
// On state: primary fill. Shape is inset from the hit-box by Theming.spacing
// on each side so it reads as contained within the parent pill.

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Properties -----------------------------------------------------------

    property var shape: MaterialShape.Shape.Circle
    property string iconName: ""
    property real buttonSize: 60 * Theming.paddingMultiplier
    property real iconSize: Theming.iconSizeMd
    property bool active: false
    property bool clickable: true

    signal clicked

    // --- Dimensions -----------------------------------------------------------

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: buttonSize
    height: buttonSize

    // --- Background shape -----------------------------------------------------
    // Inset from the hit-box by Theming.spacing on each side so the shape reads
    // as contained within the pill rather than filling the entire touch target.

    MaterialShape {
        id: shapeBg

        anchors.centerIn: parent
        implicitSize: root.buttonSize - 2 * Theming.spacing
        shape: root.shape
        color: root.active ? Theming.primary : Theming.secondaryContainer

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort4
            }
        }
    }

    // --- Hover / press tint overlay -------------------------------------------

    MaterialShape {
        id: tintOverlay

        readonly property real _opacity: (root.clickable && ma.containsPress) ? Theming.opacityPress : ((root.clickable && ma.containsMouse) ? Theming.opacityHover : 0)

        anchors.centerIn: parent
        implicitSize: root.buttonSize - 2 * Theming.spacing
        shape: root.shape
        color: root.active ? Theming.primaryOn : Theming.secondaryContainerOn
        opacity: _opacity
        visible: _opacity > 0

        Behavior on opacity {
            NumberAnimation {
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
        // ponytail: full-box ripple; minor overflow into the inset margin.
        // Mask via MultiEffect later if tighter bounds are needed.
        rippleColor: root.active ? Theming.primaryOn : Theming.secondaryContainerOn
        z: 1
    }

    // --- Icon -----------------------------------------------------------------

    MatusIcon {
        width: parent.width
        height: parent.height
        text: root.iconName
        color: root.active ? Theming.primaryOn : Theming.secondaryContainerOn
        font.pixelSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        z: 2

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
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
            if (root.clickable)
                ripple.triggerRipple(mouse.x, mouse.y);
            else
                mouse.accepted = false;
        }
        onClicked: {
            if (root.clickable)
                root.clicked();
        }
    }
}
