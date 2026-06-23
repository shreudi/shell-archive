import QtQuick
import QtQuick.Layouts
import qs.Core

MouseArea {
    id: root

    default property alias contentData: contentSlot.data

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: contentSlot.childrenRect.width
    implicitHeight: contentSlot.childrenRect.height
    width: implicitWidth
    height: implicitHeight

    Item {
        id: contentSlot
    }
}
