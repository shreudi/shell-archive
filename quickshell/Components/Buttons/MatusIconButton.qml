import QtQuick
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    // Variable-font fill axis for the icon (0 outlined → 1 filled)
    property real iconFill: 0
    property bool active: false
    property int restShape: MaterialShape.Shape.Circle
    property int morphShape: MaterialShape.Shape.Cookie9Sided

    // Type of engage for the morph
    enum Engage {
        Leap,
        Morph
    }

    property int engage: MatusIconButton.Engage.Leap
    property int buttonSize: Theming.iconCircleSize
    property int iconSize: Theming.iconSizeSm
    property bool spinning: false
    property bool clickable: true
    property bool leapOnActiveHover: false
    property alias hovered: ma.containsMouse
    readonly property bool showCookie: (root.clickable && ma.containsMouse) || root.active
    // Flat mode: no own background — the wrapping group pill paints the slot
    // (segmented bar mode); active state reads through the icon color instead.
    property bool flat: false
    property color iconColor: root.active && !root.flat ? Theming.primaryOn : Theming.primary
    property var customBgColor: null
    property var customHover: null
    property var customIcon: null
    property var customRipple: null
    property alias iconRotation: iconText.rotation

    signal clicked

    // Plays the leap animation if in Leap mode
    function triggerLeap() {
        if (root.engage === MatusIconButton.Engage.Morph)
            return;

        if (!materialBg.springSettled)
            return;

        materialBg.leapRotation = materialBg.leapStartAngle;
        materialBg.springSettled = false;
        materialSpringClock.restart();
    }

    // Morph + leap on every showCookie engage (hover/active) — steady-shape
    // buttons included, so inactive ones still spin on hover.
    onShowCookieChanged: {
        if (root.showCookie)
            root.triggerLeap();
    }

    // Active buttons never see a showCookie edge on hover — replay the leap
    // only if the consumer opted in.
    onHoveredChanged: {
        if (root.hovered && root.active && root.leapOnActiveHover)
            root.triggerLeap();
    }

    width: buttonSize
    height: buttonSize
    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: width / 2
    color: "transparent"

    MaterialShape {
        id: materialBg

        readonly property real stiffness: 180
        readonly property real dampingRatio: 0.99
        readonly property real visibilityThreshold: 0.005
        readonly property real leapStartAngle: -35
        readonly property real springWn: Math.sqrt(stiffness)
        readonly property real springWd: springWn * Math.sqrt(1 - dampingRatio * dampingRatio)
        readonly property real springZa: dampingRatio * springWn
        readonly property real springR: springZa / springWd
        readonly property real springDuration: Math.log(visibilityThreshold * Math.sqrt(1 - dampingRatio * dampingRatio)) / (-springZa)

        property real leapRotation: 0
        property bool springSettled: true

        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        visible: !root.flat
        shape: root.showCookie ? root.morphShape : root.restShape
        color: root.active ? (root.customBgColor !== null ? root.customBgColor : Theming.primary) : (root.showCookie ? (root.customHover !== null ? root.customHover : (root.customBgColor !== null ? root.customBgColor : Theming.primaryContainer)) : (root.customBgColor !== null ? root.customBgColor : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)))
        transformOrigin: Item.Center
        rotation: leapRotation

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        ElapsedTimer {
            id: materialSpringClock
        }

        FrameAnimation {
            running: !materialBg.springSettled && materialBg.visible
            onTriggered: {
                const t = materialSpringClock.elapsed();
                if (t >= materialBg.springDuration) {
                    materialBg.leapRotation = 0;
                    materialBg.springSettled = true;
                    return;
                }
                const decay = Math.exp(-materialBg.springZa * t);
                const pos = 1 - decay * (Math.cos(materialBg.springWd * t) + materialBg.springR * Math.sin(materialBg.springWd * t));
                materialBg.leapRotation = materialBg.leapStartAngle * (1 - pos);
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        // Per-corner overrides (Rectangle built-ins, 0 = unset) for hosts that
        // need seam-aware clipping; fall back to the uniform circle radius.
        topLeftRadius: root.topLeftRadius > 0 ? root.topLeftRadius : root.radius
        topRightRadius: root.topRightRadius > 0 ? root.topRightRadius : root.radius
        bottomLeftRadius: root.bottomLeftRadius > 0 ? root.bottomLeftRadius : root.radius
        bottomRightRadius: root.bottomRightRadius > 0 ? root.bottomRightRadius : root.radius
        rippleColor: root.customRipple !== null ? root.customRipple : (root.active ? Theming.primaryOn : Theming.primary)
        z: 1
    }

    MatusIcon {
        id: iconText

        width: parent.width
        height: parent.height
        text: root.iconName
        fill: root.iconFill
        color: root.flat ? (root.active ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)) : root.active ? (root.customIcon !== null ? root.customIcon : Theming.primaryOn) : (root.showCookie ? (root.customIcon !== null ? root.customIcon : (root.customBgColor === null && root.customHover === null ? Theming.primaryContainerOn : root.iconColor)) : root.iconColor)
        font.pixelSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        transformOrigin: Item.Center
        z: 1

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RotationAnimator on rotation {
            running: root.spinning
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: MatusMotion.durationExtraLong4
            onRunningChanged: {
                if (!running)
                    iconText.rotation = 0;
            }
        }
    }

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
