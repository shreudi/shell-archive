import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string message: ""
    property bool isOpen: false

    signal dismissed()

    function show(msg) {
        root.message = msg;
        root.isOpen = true;
        dismissTimer.restart();
    }

    function dismiss() {
        root.isOpen = false;
    }

    implicitWidth: toastContent.implicitWidth + 48
    implicitHeight: toastContent.implicitHeight + 24
    color: Theming.withAlpha(Theming.error, 0.95)
    radius: Math.min(Theming.radius, Math.min(width, height) / 2)
    opacity: isOpen ? 1 : 0
    scale: isOpen ? 1 : 0.6
    visible: opacity > 0

    RowLayout {
        id: toastContent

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
            font.pixelSize: Math.round(Theming.fontSize * 1.1)
            text: root.message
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
            easing.type: isOpen ? Easing.OutCubic : Easing.InCubic
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: isOpen ? Easing.OutCubic : Easing.InBack
        }

    }

}
