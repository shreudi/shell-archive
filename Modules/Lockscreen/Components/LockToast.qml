import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property bool isOpen: false
    readonly property real _hPad: Theming.spacingMd
    readonly property real _vPad: Theming.spacingMd

    signal dismissed()

    function show() {
        root.isOpen = true;
        dismissTimer.restart();
    }

    function dismiss() {
        root.isOpen = false;
    }

    implicitWidth: contentRow.implicitWidth + root._hPad * 2
    implicitHeight: contentRow.implicitHeight + root._vPad * 2
    width: implicitWidth
    height: implicitHeight
    color: Theming.withAlpha(Theming.error, 0.95)
    // Pill-shaped toast: radius follows height/2 at default scale (full pill),
    // and scales down with the Appearance > Corner roundness setting.
    radius: Math.min(Theming.radiusMultiplier * height / 2, height / 2)
    opacity: isOpen ? 1 : 0
    scale: isOpen ? 1 : 0.6
    visible: opacity > 0

    RowLayout {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theming.spacing

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Math.round(Theming.iconSize * 1.1)
            text: "\ue000"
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

    Connections {
        function onIsOpenChanged() {
            if (!root.isOpen)
                root.dismissed();

        }

        target: root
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
