import QtQuick
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property bool active: true
    property int buttonSize: Theming.iconCircleSize
    property int iconSize: Theming.iconSizeSm
    property alias hovered: ma.containsMouse
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0
    property real rippleMaxRadius: 0
    property bool rippleEnabled: true

    signal clicked()

    function triggerRipple(px, py) {
        if (!root.rippleEnabled)
            return ;

        const d = (ox, oy) => {
            return ox * ox + oy * oy;
        };
        rippleFx.rippleCenterX = px;
        rippleFx.rippleCenterY = py;
        rippleMaxRadius = Math.sqrt(Math.max(d(px, py), d(px, root.height - py), d(root.width - px, py), d(root.width - px, root.height - py)));
        rippleAnim.restart();
    }

    width: buttonSize
    height: buttonSize
    implicitWidth: width
    implicitHeight: height
    radius: width / 2
    color: root.active ? Theming.surfaceContainerHighest : "transparent"

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, root._stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }

        }

    }

    ShaderEffect {
        id: rippleFx

        property real rippleCenterX: 0
        property real rippleCenterY: 0
        property real rippleRadius: 0
        property real rippleOpacity: 0
        property real widthPx: root.width
        property real heightPx: root.height
        property real cornerRadiusPx: root.radius
        property real offsetX: 0
        property real offsetY: 0
        property real parentWidth: root.width
        property real parentHeight: root.height
        property vector4d rippleCol: Qt.vector4d(Theming.primary.r, Theming.primary.g, Theming.primary.b, 1)

        anchors.fill: parent
        visible: root.rippleEnabled && rippleAnim.running
        blending: true
        fragmentShader: Qt.resolvedUrl("../Shaders/qsb/ripple.frag.qsb")
    }

    SequentialAnimation {
        id: rippleAnim

        PropertyAction {
            target: rippleFx
            property: "rippleRadius"
            value: 0
        }

        PropertyAction {
            target: rippleFx
            property: "rippleOpacity"
            value: Theming.opacityPress
        }

        ParallelAnimation {
            NumberAnimation {
                target: rippleFx
                property: "rippleRadius"
                from: 0
                to: root.rippleMaxRadius
                duration: Theming.plainDurationLong2
                easing.type: Easing.OutQuad
            }

            SequentialAnimation {
                PauseAnimation {
                    duration: Theming.plainDurationMedium2
                }

                NumberAnimation {
                    target: rippleFx
                    property: "rippleOpacity"
                    to: 0
                    duration: Theming.plainDurationLong2
                }

            }

        }

    }

    Text {
        width: parent.width
        height: parent.height
        text: root.iconName
        color: root.active ? Theming.primary : Theming.surfaceVariantOn
        font.family: Theming.fontFamilyIcon
        font.pixelSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        z: 1
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            root.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }

}
