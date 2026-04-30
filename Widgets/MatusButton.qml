import QtQuick
import qs.Common
import qs.Widgets

Rectangle {
    id: root

    enum Variant {
        Filled,
        Tonal,
        Text
    }

    property string text: ""
    property string iconName: ""
    property int iconSize: Theme.fontSizeLarge
    property int variant: MatusButton.Variant.Filled
    property bool hovered: mouseArea.containsMouse
    property bool pressed: mouseArea.pressed
    property bool enableScaleAnimation: true
    property int buttonHeight: 36
    property int horizontalPadding: Theme.spacingL

    signal clicked

    readonly property color _bgColor: {
        switch (variant) {
        case MatusButton.Variant.Filled:
            return Theme.primary
        case MatusButton.Variant.Tonal:
            return Theme.secondaryContainer
        case MatusButton.Variant.Text:
        default:
            return "transparent"
        }
    }

    readonly property color _textColor: {
        switch (variant) {
        case MatusButton.Variant.Filled:
            return Theme.primaryOn
        case MatusButton.Variant.Tonal:
            return Theme.secondaryContainerOn
        case MatusButton.Variant.Text:
        default:
            return Theme.primary
        }
    }

    width: Math.max(contentRow.implicitWidth + horizontalPadding * 2, 56)
    height: buttonHeight
    radius: Theme.cornerRadius
    color: _bgColor
    opacity: enabled ? 1 : 0.4
    scale: (enableScaleAnimation && pressed) ? 0.97 : 1.0

    Behavior on scale {
        enabled: enableScaleAnimation
        MatusAnim {
            duration: 100
            easing.bezierCurve: Theme.expressiveCurves.standard
        }
    }

    Rectangle {
        id: stateLayer
        anchors.fill: parent
        radius: parent.radius
        color: {
            if (pressed) return Theme.withAlpha(root._textColor, 0.20)
            if (hovered) return Theme.withAlpha(root._textColor, 0.12)
            return "transparent"
        }

        Behavior on color {
            MatusColorAnim {
                duration: Theme.shortDuration
                easing.bezierCurve: Theme.expressiveCurves.standardDecel
            }
        }
    }

    MatusRipple {
        id: rippleLayer
        rippleColor: root._textColor
        cornerRadius: root.radius
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: Theme.spacingS

        MatusIcon {
            iconName: root.iconName
            iconSize: root.iconSize
            color: root._textColor
            visible: root.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.text
            font.pixelSize: Theme.fontSizeBody
            font.family: Theme.defaultFontFamily
            font.weight: Font.Medium
            color: root._textColor
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.enabled
        onPressed: mouse => {
            rippleLayer.trigger(mouse.x, mouse.y)
        }
        onClicked: root.clicked()
    }
}
