import QtQuick
import qs.Common

Rectangle {
    id: root

    signal clicked

    property real targetOpacity: 0.4
    property color scrimColor: Theme.scrim

    anchors.fill: parent
    color: Theme.withAlpha(scrimColor, targetOpacity)
    opacity: visible ? 1 : 0
    visible: false

    Behavior on opacity {
        MatusAnim {
            duration: Theme.expressiveDurations.normal
            easing.bezierCurve: Theme.expressiveCurves.standard
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
