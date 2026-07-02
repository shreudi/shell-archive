import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    property string iconName: ""
    property string text: ""
    property bool active: false
    property bool showIcon: true
    property bool showText: true
    property int textAlignment: Text.AlignLeft
    property real iconSize: Theming.iconSizeSm
    property real buttonHeight: Theming.rowHeightSlim + Theming.spacingSm
    property var customColor: null
    property var customTextColor: null
    property bool animateIconRotation: false
    readonly property real contentWidth: contentRow.implicitWidth + Theming.spacingLg * 2
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked

    implicitHeight: root.buttonHeight
    implicitWidth: root.contentWidth
    radius: Theming.radius
    color: root.customColor !== null ? root.customColor : (root.active ? Theming.primaryContainer : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency))
    opacity: root.enabled ? 1 : Theming.opacityDisabled

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: {
            var baseColor = root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryContainerOn : Theming.primary);
            return Theming.withAlpha(baseColor, root._stateOpacity);
        }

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

        Item {
            id: iconContainer

            visible: root.showIcon && root.iconName !== ""
            implicitWidth: root.iconSize
            Layout.fillHeight: true

            MatusIcon {
                id: iconText

                anchors.centerIn: parent
                text: root.iconName
                color: root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn)
                font.pixelSize: root.iconSize

                RotationAnimator on rotation {
                    running: root.animateIconRotation
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 1000
                }
            }
        }

        Text {
            visible: root.showText && root.text !== ""
            text: root.text
            color: root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryContainerOn : Theming.surfaceOn)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesDemiBold
            renderType: Text.QtRendering // look better here
            Layout.fillWidth: true
            Layout.fillHeight: true
            elide: Text.ElideRight
            horizontalAlignment: root.textAlignment
            verticalAlignment: Text.AlignVCenter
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

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theming.plainDurationShort4
            easing.type: Easing.OutQuad
        }
    }
}
