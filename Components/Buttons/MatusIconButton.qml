import QtQuick
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    enum Variant {
        Default,
        Filled
    }

    property string iconName: ""
    property bool active: false
    property bool flat: false
    property int variant: MatusIconButton.Variant.Default
    property int buttonSize: Theming.iconCircleSize
    property int iconSize: Theming.iconSizeSm
    property bool spinning: false
    property alias hovered: ma.containsMouse
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0
    readonly property color _bgColor: variant === MatusIconButton.Variant.Filled ? Theming.primary : (root.active ? Theming.primaryContainer : (root.flat ? "transparent" : Theming.surfaceContainerHighest))
    readonly property color _overlayColor: variant === MatusIconButton.Variant.Filled ? Theming.primaryOn : (root.active ? Theming.primaryContainerOn : Theming.primary)
    property color iconColor: root.active ? Theming.primaryContainerOn : Theming.primary
    property alias iconRotation: iconText.rotation

    signal clicked

    width: buttonSize
    height: buttonSize
    implicitWidth: width
    implicitHeight: height
    radius: width / 2
    color: variant === MatusIconButton.Variant.Filled ? Theming.primary : (root.flat && !root.active ? "transparent" : Theming.withAlpha(root._bgColor, MatusConfig.layerTransparency))

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theming.withAlpha(root._overlayColor, root._stateOpacity)
        visible: root._stateOpacity > 0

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
        rippleColor: root.variant === MatusIconButton.Variant.Filled ? Theming.primaryOn : (root.active ? Theming.primaryContainerOn : Theming.primary)
        z: 1
    }

    MatusIcon {
        id: iconText

        width: parent.width
        height: parent.height
        text: root.iconName
        color: variant === MatusIconButton.Variant.Filled ? Theming.primaryOn : root.iconColor
        font.pixelSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        transformOrigin: Item.Center
        z: 1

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
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }
}
