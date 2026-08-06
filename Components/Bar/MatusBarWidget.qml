import QtQuick
import QtQuick.Layouts
import qs.Core

MouseArea {
    id: root

    // --- Public API ---
    default property alias contentData: contentSlot.data
    // Horizontal padding gives plain (background-less) widgets breathing room
    // so content doesn't sit flush at the hit-area edges.
    readonly property int padH: Math.round(Theming.spacingSm * Theming.paddingMultiplier)

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: contentSlot.childrenRect.width + padH * 2
    implicitHeight: contentSlot.childrenRect.height
    width: implicitWidth
    height: implicitHeight

    // Content host — children land here via the contentData alias.
    Item {
        id: contentSlot

        x: root.padH
    }
}
