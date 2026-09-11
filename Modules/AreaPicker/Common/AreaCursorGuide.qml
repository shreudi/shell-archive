pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Dynamic cursor guide indicator following the mouse cursor in the area picker
Item {
    id: root

    // --- Public API ---
    property string iconName: "crop_free"
    property int margins: Math.round(8 * Theming.spacingMultiplier)

    implicitWidth: content.implicitWidth + margins * 2
    implicitHeight: content.implicitHeight + margins * 2

    Rectangle {
        id: content

        anchors.centerIn: parent
        implicitWidth: Math.round(32 * Theming.paddingMultiplier)
        implicitHeight: Math.round(32 * Theming.paddingMultiplier)

        topLeftRadius: Math.round(4 * Theming.radiusMultiplier)
        topRightRadius: Math.round(16 * Theming.radiusMultiplier)
        bottomLeftRadius: Math.round(16 * Theming.radiusMultiplier)
        bottomRightRadius: Math.round(16 * Theming.radiusMultiplier)

        color: Theming.primary

        MatusIcon {
            anchors.centerIn: parent
            text: root.iconName
            font.pixelSize: Theming.fontSizeNormal
            color: Theming.primaryOn
        }
    }
}
