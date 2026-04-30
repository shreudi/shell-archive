import QtQuick
import qs.Common
import qs.Widgets

MouseArea {
    id: root

    property bool disabled: false
    property color stateColor: Theme.textPrimary
    property real cornerRadius: parent && parent.radius !== undefined ? parent.radius : Theme.cornerRadius
    property var tooltipText: null
    property string tooltipSide: "bottom"
    property bool enableRipple: true

    readonly property real stateOpacity: disabled ? 0 : pressed ? 0.12 : containsMouse ? 0.08 : 0

    anchors.fill: parent
    cursorShape: disabled ? undefined : Qt.PointingHandCursor
    hoverEnabled: true

    signal actionClicked
    signal actionEntered
    signal actionExited

    onPressed: mouse => {
        if (!disabled && enableRipple) {
            rippleLayer.trigger(mouse.x, mouse.y)
        }
    }

    Rectangle {
        id: stateRect
        anchors.fill: parent
        radius: root.cornerRadius
        color: Qt.rgba(root.stateColor.r, root.stateColor.g, root.stateColor.b, root.stateOpacity)

        Behavior on color {
            MatusColorAnim {
                duration: Theme.shortDuration
                easing.bezierCurve: Theme.expressiveCurves.standardDecel
            }
        }
    }

    MatusRipple {
        id: rippleLayer
        anchors.fill: parent
        rippleColor: root.stateColor
        cornerRadius: root.cornerRadius
        enableRipple: root.enableRipple
    }

    Timer {
        id: hoverDelay
        interval: 400
        repeat: false
        onTriggered: {
            tooltip.show(root.tooltipText, root, 0, 0, root.tooltipSide)
        }
    }

    onContainsMouseChanged: {
        if (containsMouse) {
            root.actionEntered()
            if (tooltipText) hoverDelay.restart()
        } else {
            root.actionExited()
            if (tooltipText) {
                hoverDelay.stop()
                tooltip.hide()
            }
        }
    }

    onClicked: mouse => {
        root.actionClicked()
    }

    MatusTooltip {
        id: tooltip
    }
}
