import QtQuick
import QtQuick.Effects
import qs.Common

Item {
    id: root

    property alias source: image.source
    property alias imageStatus: image.status
    property color fallbackColor: Theme.primary
    property real imageSize: Math.min(width, height)

    implicitWidth: 40
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.fallbackColor
        visible: image.status !== Image.Ready
    }

    Item {
        id: mask
        anchors.fill: parent
        visible: false
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "white"
        }
    }

    Image {
        id: image
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.imageSize
        sourceSize.height: root.imageSize
        visible: status === Image.Ready
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.color: Theme.outline
        border.width: 1
        antialiasing: true
    }
}
