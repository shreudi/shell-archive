pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Dynamic cursor indicator / guide for the screen snip overlay (pedro-style).
// Floats directly at the pointer during hover, and anchors cleanly to the
// bottom-right corner of the selection during active dragging.
Item {
    id: root

    // --- Public API ---
    property string iconName: "crop_free"
    property int margins: 8

    implicitWidth: content.implicitWidth + margins * 2
    implicitHeight: content.implicitHeight + margins * 2

    Rectangle {
        id: content

        anchors.centerIn: parent
        implicitWidth: 32
        implicitHeight: 32

        topLeftRadius: 4
        topRightRadius: 16
        bottomLeftRadius: 16
        bottomRightRadius: 16

        color: Theming.primary

        Text {
            anchors.centerIn: parent
            text: root.iconName
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeNormal
            color: Theming.primaryOn
        }
    }
}
