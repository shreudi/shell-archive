import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

MaterialShape {
    id: root

    // --- Public API ---
    property string iconName: ""
    property string labelText: ""
    property real verticalCenterOffset: 0
    property real spacing: Theming.spacing

    // --- Animations & State ---
    property real leapRotation: 0
    property bool springSettled: true

    // --- Physics Constants ---
    readonly property real stiffness: 180
    readonly property real dampingRatio: 0.99
    readonly property real visibilityThreshold: 0.005
    readonly property real leapStartAngle: -35
    readonly property real springWn: Math.sqrt(stiffness)
    readonly property real springWd: springWn * Math.sqrt(1 - dampingRatio * dampingRatio)
    readonly property real springZa: dampingRatio * springWn
    readonly property real springR: springZa / springWd
    readonly property real springDuration: Math.log(visibilityThreshold * Math.sqrt(1 - dampingRatio * dampingRatio)) / (-springZa)

    function triggerLeap() {
        leapRotation = leapStartAngle;
        springSettled = false;
        springClock.restart();
    }

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: verticalCenterOffset
    shape: MaterialShape.Shape.Cookie9Sided
    color: Theming.primaryContainer
    implicitSize: 150 * Theming.paddingMultiplier
    transformOrigin: Item.Center
    rotation: leapRotation

    ElapsedTimer {
        id: springClock
    }

    FrameAnimation {
        running: !root.springSettled
        onTriggered: {
            const t = springClock.elapsed();
            if (t >= root.springDuration) {
                root.leapRotation = 0;
                root.springSettled = true;
                return;
            }
            const decay = Math.exp(-root.springZa * t);
            const pos = 1 - decay * (Math.cos(root.springWd * t) + root.springR * Math.sin(root.springWd * t));
            root.leapRotation = root.leapStartAngle * (1 - pos);
        }
    }

    Column {
        anchors.centerIn: parent
        transformOrigin: Item.Center
        rotation: -parent.rotation
        spacing: root.spacing

        MatusIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.iconName
            color: Theming.primaryContainerOn
            font.pixelSize: Theming.iconSizeXXl
            opacity: Theming.opacityNearFull
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.labelText
            color: Theming.primaryContainerOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            opacity: Theming.opacityNearFull
        }
    }
}
