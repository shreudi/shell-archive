import QtQuick
import QtQuick.Layouts
import qs.Core

MouseArea {
    id: root

    default property alias contentData: contentSlot.data

    // Horizontal padding gives plain (background-less) widgets breathing room
    // so content doesn't sit flush at the hit-area edges. Mirrors the pill
    // widget's _padH pattern but smaller, since there's no fill behind it.
    readonly property real _s: Theming.paddingMultiplier
    readonly property int _padH: Math.round(Theming.spacingSm * _s)

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: contentSlot.childrenRect.width + _padH * 2
    implicitHeight: contentSlot.childrenRect.height
    width: implicitWidth
    height: implicitHeight

    Item {
        id: contentSlot

        x: root._padH
    }
}
