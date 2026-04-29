import QtQuick
import qs.Common

Rectangle {
    id: root

    property color bgColor: Theme.surfaceContainer
    property real bgAlpha: 1.0
    property alias rectRadius: root.radius
    property alias rectColor: root.color

    radius: Theme.cornerRadius
    color: Theme.withAlpha(root.bgColor, root.bgAlpha)
    antialiasing: true
}
