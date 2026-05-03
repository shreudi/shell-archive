import QtQuick
import qs.Common

Item {
    id: root

    property string iconName: ""
    property alias color: icon.color
    property alias iconSize: icon.font.pixelSize
    property bool filled: false
    property int weight: filled ? 500 : 400
    property real fill: filled ? 1.0 : 0.0
    property int grade: 0

    implicitWidth: Math.round(iconSize)
    implicitHeight: Math.round(iconSize)

    Text {
        id: icon

        anchors.fill: parent

        text: root.iconName
        font.family: Theme.iconFontFamily
        font.pixelSize: 20
        font.weight: root.weight
        font.variableAxes: ({
            "FILL": root.fill,
            "GRAD": root.grade,
            "opsz": 24,
            "wght": root.weight
        })
        color: Theme.textPrimary
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        antialiasing: true
    }
}
