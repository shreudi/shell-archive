pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Trailing device-row action icon (disconnect/forget) with its own hover
// MouseArea — safe inside DeviceListRow, whose row-level MouseArea sits at
// z: -1 behind the content.
MatusIcon {
    id: root

    // --- Public API ---
    // Icon tint when not hovered; rows on primaryContainer pass
    // primaryContainerOn, everything else keeps the muted default.
    property color restColor: Theming.surfaceVariantOn

    signal clicked

    // --- Bindings ---
    color: actionArea.containsMouse ? Theming.error : root.restColor
    font.pixelSize: Theming.iconSizeSm
    Layout.alignment: Qt.AlignVCenter

    MouseArea {
        id: actionArea

        anchors.fill: parent
        anchors.margins: -Theming.spacingSm
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: function (mouse) {
            mouse.accepted = true;
            root.clicked();
        }
    }
}
