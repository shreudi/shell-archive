import QtQuick
import QtQuick.Layouts
import qs.Core

// Plain (background-less) bar widget shell — MouseArea + content slot with
// horizontal breathing room. Base of the bar widget family.
MouseArea {
    id: root

    // --- Public API ---
    default property alias contentData: contentSlot.data

    // --- Layout ---
    // Horizontal breathing room so content doesn't sit flush at the hit-area edges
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
