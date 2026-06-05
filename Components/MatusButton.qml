import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string text: ""
    property bool active: false
    property bool showIcon: true
    property bool showText: true
    property int textAlignment: Text.AlignLeft
    property real buttonHeight: Theming.rowHeightSlim + Theming.spacingSm
    readonly property real contentWidth: contentRow.implicitWidth + Theming.spacingLg * 2
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked()

    implicitHeight: root.buttonHeight
    radius: Theming.radius
    color: root.active ? Theming.primaryContainer : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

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

    RowLayout {
        id: contentRow

        anchors.fill: parent
        anchors.leftMargin: Theming.spacingLg
        anchors.rightMargin: Theming.spacingLg
        spacing: Theming.spacingSm
        z: 1

        Text {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: root.showText && root.text !== ""
            text: root.text
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
            Layout.fillWidth: true
            elide: Text.ElideRight
            horizontalAlignment: root.textAlignment
        }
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
