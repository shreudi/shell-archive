import "notifUtils.js" as NotifUtils
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

PanelWindow {
    id: root

    required property var barWindow
    readonly property int popupWidth: 380
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0

    function _reposition() {
        if (!barWindow || !barWindow.screen)
            return ;

        root.screen = barWindow.screen;
        var screenW = barWindow.screen.width;
        root.WlrLayershell.margins.left = screenW - popupWidth - Theming.barPadding - root._overshootBuffer;
        root.WlrLayershell.margins.top = barWindow.implicitHeight + Theming.barPadding * 2;
    }

    WlrLayershell.namespace: "matushell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    color: "transparent"
    anchors.left: true
    anchors.top: true
    implicitWidth: popupWidth + root._overshootBuffer
    implicitHeight: {
        var h = NotifUtils.computePopupHeight(popupColumn, Theming.spacingSm);
        return Math.min(h + Theming.barHeight + Theming.barPadding * 2, root.screen ? root.screen.height - Theming.barMargin : 800);
    }
    visible: MatusNotificationService.popups.length > 0
    Component.onCompleted: {
        _reposition();
        MatusLogger.log("Notif", "Notification popup container ready");
    }

    Item {
        width: root.popupWidth + root._overshootBuffer
        height: root.implicitHeight

        Column {
            id: popupColumn

            x: root._overshootBuffer
            width: root.popupWidth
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
            popupComp.createObject(popupColumn, {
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
