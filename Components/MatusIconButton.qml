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

    signal clicked()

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

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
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
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }

}
