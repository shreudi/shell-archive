import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

MouseArea {
    id: root

    hoverEnabled: true
    Layout.alignment: Qt.AlignVCenter

    property alias tooltipContent: tooltip.contentComponent
    default property alias contentData: contentSlot.data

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
