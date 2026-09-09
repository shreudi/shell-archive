import QtQuick
import qs.Core
import qs.Components.Visual

// CC quick-action tile: pill-to-square radius morph paired with
// a FILL-axis icon flip — filled glyph on the primary tile when active,
// outlined glyph on the neutral tile when off.
Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property string offIconName: ""
    property bool active: false
    property real buttonHeight: Math.round(48 * Theming.paddingMultiplier)
    property real iconSize: Theming.iconSizeLg

    // --- Local State ---
    readonly property real activeRadius: Math.round(16 * Theming.radiusMultiplier)
    readonly property real pressedRadius: Math.round(12 * Theming.radiusMultiplier)
    readonly property real targetRadius: ma.containsPress ? pressedRadius : (root.active ? activeRadius : root.height / 2)
    readonly property real stateOpacity: ma.containsPress ? Theming.opacityPress : (ma.containsMouse ? Theming.opacityHover : 0)

    signal clicked

    height: buttonHeight
    implicitHeight: buttonHeight
    radius: root.targetRadius
    color: root.active ? Theming.primary : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    opacity: root.enabled ? 1 : Theming.opacityDisabled

    // Hover/press state scrim over the tile color
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theming.withAlpha(root.active ? Theming.primaryOn : Theming.primary, root.stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        rippleColor: root.active ? Theming.primaryOn : Theming.primary
    }

    // State icon — filled when active, outlined when off
    MatusIcon {
        anchors.centerIn: parent
        text: root.active || root.offIconName === "" ? root.iconName : root.offIconName
        fill: root.active ? 1 : 0
        color: root.active ? Theming.primaryOn : Theming.surfaceVariantOn
        font.pixelSize: root.iconSize

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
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

    Behavior on radius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }
}
