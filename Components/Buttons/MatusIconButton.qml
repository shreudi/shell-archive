import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property bool active: false
    // Shapes drive behavior: differing rest/morph shapes play the plugin's
    // shape morph plus the spring leap when showCookie engages; equal shapes
    // keep one steady shape and spring-leap on every showCookie engage.
    property int restShape: MaterialShape.Shape.Circle
    property int morphShape: MaterialShape.Shape.Cookie9Sided
    property int buttonSize: Theming.iconCircleSize
    property int iconSize: Theming.iconSizeSm
    property bool spinning: false
    property bool clickable: true
    property bool leapOnActiveHover: false
    property alias hovered: ma.containsMouse
    readonly property bool showCookie: (root.clickable && ma.containsMouse) || root.active
    property color iconColor: root.active ? Theming.primaryOn : Theming.primary
    property var customBgColor: null
    property var customHover: null
    property var customIcon: null
    property var customRipple: null
    property alias iconRotation: iconText.rotation

    signal clicked

    // Replays the spring leap (enter rotation). Shared by the show/hide
    // transition and the active-hover replay below. A no-op while a previous
    // leap is still settling — the settle duration doubles as the coalescing
    // window for backend properties that bounce their state (e.g. NM's
    // rfkill-coupled wifiEnabled, see gotchas §15): a re-engage mid-spin is
    // backend echo, not new state, and would double-spin the button.
    function triggerLeap() {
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

    // width/implicitWidth both needed: width for standalone placement,
    // implicitWidth for Layout sizing — not a redundant pair.
    width: buttonSize
    height: buttonSize
    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: width / 2
    color: "transparent"

    // Background shape: restShape morphs to morphShape via the plugin's
    // built-in shape morph when showCookie engages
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

        anchors.fill: parent
        visible: true
        shape: root.showCookie ? root.morphShape : root.restShape
        color: root.active ? Theming.primary : (root.showCookie ? (root.customHover !== null ? root.customHover : (root.customBgColor !== null ? root.customBgColor : Theming.primaryContainer)) : (root.customBgColor !== null ? root.customBgColor : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)))
        transformOrigin: Item.Center
        rotation: leapRotation

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort4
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
        rippleColor: root.customRipple !== null ? root.customRipple : (root.active ? Theming.primaryOn : Theming.primary)
        z: 1
    }

    MatusIcon {
        id: iconText

        width: parent.width
        height: parent.height
        text: root.iconName
        color: root.active ? Theming.primaryOn : (root.showCookie ? (root.customIcon !== null ? root.customIcon : (root.customBgColor === null && root.customHover === null ? Theming.primaryContainerOn : root.iconColor)) : root.iconColor)
        font.pixelSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        transformOrigin: Item.Center
        z: 1

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }

        RotationAnimator on rotation {
            running: root.spinning
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: Theming.plainDurationExtraLong4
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
