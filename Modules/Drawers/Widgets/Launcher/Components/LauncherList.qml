pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

Rectangle {
    id: root

    property var model
    property Component delegate
    property int maxVisibleItems: 8
    property int rowHeight: Theming.rowHeightTall

    property alias currentIndex: listView.currentIndex
    property alias count: listView.count
    property alias contentY: listView.contentY
    property alias contentHeight: listView.contentHeight
    property alias listView: listView

    function incrementCurrentIndex() {
        if (listView.count > 0) {
            listView.incrementCurrentIndex();
            listView.positionViewAtIndex(listView.currentIndex, ListView.Contain);
        }
    }

    function decrementCurrentIndex() {
        if (listView.count > 0) {
            listView.decrementCurrentIndex();
            listView.positionViewAtIndex(listView.currentIndex, ListView.Contain);
        }
    }

    function positionViewAtIndex(index, mode) {
        listView.positionViewAtIndex(index, mode);
    }

    height: (model && model.length > 0) ? Math.min(maxVisibleItems * rowHeight, listView.contentHeight) : 0
    visible: height > 0
    radius: Theming.radius
    color: "transparent"
    clip: true

    Behavior on height {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    ListView {
        id: listView

        anchors.fill: parent
        model: root.model
        delegate: root.delegate
        currentIndex: -1
        clip: true
        spacing: 0
        highlightMoveDuration: Theming.plainDurationShort2
        highlightMoveVelocity: -1
    }
}
