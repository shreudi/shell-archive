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

    implicitHeight: root.buttonHeight
    radius: Theming.radius
    color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHigh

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

    RowLayout {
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
            root.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }

}
