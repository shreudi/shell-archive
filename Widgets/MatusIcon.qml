import QtQuick
import qs.Common

Item {
    id: root

    property string iconName: ""
    property alias color: icon.color
    property alias iconSize: icon.font.pixelSize
    property bool filled: false
    property int weight: filled ? 500 : 400

    implicitWidth: Math.round(iconSize)
    implicitHeight: Math.round(iconSize)

    Text {
        id: icon

        anchors.fill: parent

        text: root.iconName
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
        font.weight: root.weight
        color: Theme.textPrimary
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        antialiasing: true
    }
}
