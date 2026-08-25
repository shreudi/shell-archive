pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Error toast pill shown above the card on failed authentication.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

    function show() {
        root.isOpen = true;
        dismissTimer.restart();
    }

    function dismiss() {
        root.isOpen = false;
    }

    // --- Layout ---
    implicitWidth: contentRow.implicitWidth + Theming.spacingMd * 2
    implicitHeight: contentRow.implicitHeight + Theming.spacingMd * 2
    width: implicitWidth
    height: implicitHeight
    color: Theming.withAlpha(Theming.error, 0.95)
    // Pill-shaped toast: radius follows height/2 at default scale (full pill),
    // and scales down with the Style > Scaling > Corner roundness setting.
    radius: Math.min(Theming.radiusMultiplier * height / 2, height / 2)
    opacity: isOpen ? 1 : 0
    scale: isOpen ? 1 : 0.6
    visible: opacity > 0

    RowLayout {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theming.spacing

        MatusIcon {
            font.pixelSize: Math.round(Theming.iconSize * 1.1)
            text: "error"
            color: Theming.errorOn
        }

        Text {
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarger
            font.variableAxes: Theming.fontAxesMedium
            text: "Incorrect password"
            color: Theming.errorOn
        }
    }

    Timer {
        id: dismissTimer

        interval: 3000
        onTriggered: root.dismiss()
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: root.isOpen ? Easing.OutCubic : Easing.InCubic
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: root.isOpen ? Easing.OutCubic : Easing.InBack
        }
    }
}
