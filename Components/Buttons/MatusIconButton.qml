import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Rectangle {
    id: root

    enum Variant {
        Cookie,
        CookieAlways
    }

    property string iconName: ""
    property bool active: false
    property int variant: MatusIconButton.Variant.Cookie
    property int buttonSize: Theming.iconCircleSize
    property int iconSize: Theming.iconSizeSm
    property bool spinning: false
    property bool clickable: true
    property alias hovered: ma.containsMouse
    readonly property bool _showCookie: (root.clickable && ma.containsMouse) || root.active
    property color iconColor: root.active ? Theming.primaryOn : Theming.primary
    property alias iconRotation: iconText.rotation

    signal clicked

    on_ShowCookieChanged: {
        if ((root.variant === MatusIconButton.Variant.Cookie || root.variant === MatusIconButton.Variant.CookieAlways) && root._showCookie) {
            materialBg._leapRotation = materialBg._leapStartAngle;
            materialBg._springSettled = false;
            materialSpringClock.restart();
        }
    }

    width: buttonSize
    height: buttonSize
    implicitWidth: width
    implicitHeight: height
    radius: width / 2
    color: "transparent"

    // Cookie variant: a MaterialShape renders the background shape
    MaterialShape {
        id: materialBg

        readonly property real _stiffness: 180
        readonly property real _dampingRatio: 0.99
        readonly property real _visibilityThreshold: 0.005
        readonly property real _leapStartAngle: -35
        readonly property real _springWn: Math.sqrt(_stiffness)
        readonly property real _springWd: _springWn * Math.sqrt(1 - _dampingRatio * _dampingRatio)
        readonly property real _springZa: _dampingRatio * _springWn
        readonly property real _springR: _springZa / _springWd
        readonly property real _springDuration: Math.log(_visibilityThreshold * Math.sqrt(1 - _dampingRatio * _dampingRatio)) / (-_springZa)

        property real _leapRotation: 0
        property bool _springSettled: true

        anchors.fill: parent
        visible: true
        shape: root.variant === MatusIconButton.Variant.CookieAlways ? MaterialShape.Shape.Cookie9Sided : (root._showCookie ? MaterialShape.Shape.Cookie9Sided : MaterialShape.Shape.Circle)
        color: root.active ? Theming.primary : (root._showCookie ? Theming.primaryContainer : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency))
        transformOrigin: Item.Center
        rotation: _leapRotation

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort4
            }
        }

        ElapsedTimer {
            id: materialSpringClock
        }

        FrameAnimation {
            running: !materialBg._springSettled && materialBg.visible
            onTriggered: {
                const t = materialSpringClock.elapsed();
                if (t >= materialBg._springDuration) {
                    materialBg._leapRotation = 0;
                    materialBg._springSettled = true;
                    return;
                }
                const decay = Math.exp(-materialBg._springZa * t);
                const pos = 1 - decay * (Math.cos(materialBg._springWd * t) + materialBg._springR * Math.sin(materialBg._springWd * t));
                materialBg._leapRotation = materialBg._leapStartAngle * (1 - pos);
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        rippleColor: root.active ? Theming.primaryOn : Theming.primary
        z: 1
    }

    MatusIcon {
        id: iconText

        width: parent.width
        height: parent.height
        text: root.iconName
        color: root.active ? Theming.primaryOn : ((variant === MatusIconButton.Variant.Cookie || variant === MatusIconButton.Variant.CookieAlways) && root._showCookie ? Theming.primaryContainerOn : root.iconColor)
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
            duration: 1000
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
