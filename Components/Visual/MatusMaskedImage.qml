pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

// Image clipped to a rounded shape via MultiEffect mask
Item {
    id: root

    // --- Public API ---
    property alias source: image.source
    property alias sourceSize: image.sourceSize
    property alias cache: image.cache
    property int margins: 0
    property real radius: 0

    implicitWidth: image.implicitWidth
    implicitHeight: image.implicitHeight

    Rectangle {
        id: mask

        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: root.visible && image.status === Image.Ready
    }

    Item {
        anchors.fill: parent
        layer.enabled: root.visible && image.status === Image.Ready
        layer.smooth: true

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Image {
            id: image

            anchors.fill: parent
            anchors.margins: root.margins
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
        }
    }
}
