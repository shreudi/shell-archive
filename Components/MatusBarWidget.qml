import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

MouseArea {
    id: root

    property alias tooltipContent: tooltip.contentComponent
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

    MatusTooltip {
        id: tooltip
    }

}
