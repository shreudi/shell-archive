import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

PanelWindow {
    id: root

    required property var barWindow

    WlrLayershell.namespace: "matushell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    anchors.top: true
    anchors.right: true
    implicitWidth: 380 + Theming.barMarginSide
    implicitHeight: {
        var h = Theming.barHeight + Theming.barPadding * 2;
        for (var i = 0; i < popupColumn.children.length; i++) {
            var child = popupColumn.children[i];
            if (child.implicitHeight)
                h += child.implicitHeight + Theming.spacingSm;

        }
        return Math.min(h, root.screen ? root.screen.height - Theming.barMargin : 800);
    }
    visible: MatusNotificationService.popups.length > 0
    Component.onCompleted: {
        MatusLogger.log("Notif", "Notification popup container ready");
    }

    Item {
        id: popupContainer

        anchors.fill: parent
        anchors.topMargin: Theming.barHeight + Theming.barPadding * 2
        anchors.rightMargin: 0
        anchors.leftMargin: Theming.barMarginSide
        clip: true

        Column {
            id: popupColumn

            anchors.right: parent.right
            anchors.top: parent.top
            width: 380
            spacing: Theming.spacingSm

            move: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Theming.durationMedium1
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.easingStandardDecel
                }

            }

        }

    }

    Connections {
        function onPopupAdded(notifData) {
            var popup = popupComp.createObject(popupColumn, {
                "notifData": notifData
            });
        }

        target: MatusNotificationService
    }

    Component {
        id: popupComp

        NotificationPopup {
            id: popupItem

            onDismissRequested: {
                if (notifData)
                    MatusNotificationService.dismissPopup(notifData);

                popupItem.destroy(Theming.durationMedium3 + 50);
            }

            Connections {
                function onPopupRemoved(removedData) {
                    if (removedData === popupItem.notifData)
                        popupItem.dismiss();

                }

                target: MatusNotificationService
            }

        }

    }

}
