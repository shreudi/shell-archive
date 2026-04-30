import QtQuick
import qs.Common

Rectangle {
    id: root

    property alias flickable: scrollDrag.target
    property color handleColor: Theme.textPrimary
    property real handleWidth: 4
    property real handleMinHeight: 20
    property real scrollBarOpacity: 0

    color: "transparent"
    radius: handleWidth / 2

    opacity: scrollBarOpacity

    readonly property real _ratio: flickable ? flickable.visibleArea.heightRatio : 0
    readonly property real _yPos: flickable ? flickable.visibleArea.yPosition : 0

    on_RatioChanged: fadeIn()
    on_YPosChanged: fadeIn()

    width: handleWidth + 4
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.rightMargin: 2

    property real _handleHeight: Math.max(handleMinHeight, height * _ratio)
    property real _handleY: _yPos * (height - _handleHeight)

    Rectangle {
        id: handle
        width: root.handleWidth
        height: root._handleHeight
        radius: width / 2
        color: Theme.withAlpha(root.handleColor, 0.3 * root.opacity)
        antialiasing: true
        y: root._handleY
        anchors.horizontalCenter: parent.horizontalCenter

        Behavior on color {
            MatusColorAnim {
                duration: Theme.shortDuration
            }
        }
    }

    DragHandler {
        id: scrollDrag
        target: null
        yAxis.enabled: true
        onActiveTranslationChanged: {
            if (target && target.visibleArea) {
                target.contentY = Math.max(0, Math.min(target.contentHeight - target.height,
                    target.contentY + activeTranslation.y / (target.height / target.contentHeight)))
            }
        }
    }

    function fadeIn() {
        scrollBarOpacity = 1
        fadeTimer.restart()
    }

    Timer {
        id: fadeTimer
        interval: 800
        onTriggered: root.scrollBarOpacity = 0
    }

    Behavior on opacity {
        MatusAnim {
            duration: Theme.mediumDuration
            easing.bezierCurve: Theme.expressiveCurves.standard
        }
    }
}
