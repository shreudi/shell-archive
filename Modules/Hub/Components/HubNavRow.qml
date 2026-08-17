pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Components.Visual

MatusSettingsRow {
    id: root

    signal clicked

    active: true

    MatusIcon {
        text: "chevron_right"
        color: Theming.primary
        font.pixelSize: Theming.iconSize
    }

    Rectangle {
        parent: root
        anchors.fill: parent
        radius: parent.radius
        color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
        visible: clickArea.containsMouse
    }

    MatusRipple {
        id: ripple

        parent: root
        anchors.fill: parent
        cornerRadius: parent.radius
        clip: true
    }

    MouseArea {
        id: clickArea

        parent: root
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
            Qt.callLater(function () {
                root.clicked();
            });
        }
    }
}
