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
    property real _removingHeight: 0
    readonly property real _removalAnimDuration: Theming.durationMedium1 + Theming.durationShort4 + 50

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
    visible: popupModel.count > 0 || _removingHeight > 0
    Component.onCompleted: {
        _reposition();
        MatusLogger.log("Notif", "Notification popup container ready");
    }
    implicitWidth: popupWidth + root._overshootBuffer
    implicitHeight: {
        var count = popupList.count;
        if (count === 0 && _removingHeight <= 0)
            return 0;

        var h = _removingHeight;
        for (var i = 0; i < count; i++) {
            var item = popupList.itemAtIndex(i);
            if (item)
                h += item.nonAnimHeight + Theming.spacingSm;

        }
        var maxH = root.screen ? root.screen.height - Theming.barHeight - Theming.barPadding * 2 : 800;
        return Math.min(h, maxH);
    }

    ListModel {
        id: popupModel
    }

    Connections {
        function onPopupAdded(notifData) {
            popupModel.insert(0, {
                "notifData": notifData
            });
        }

        function onPopupRemoved(notifData) {
            for (var i = 0; i < popupList.count; i++) {
                var item = popupList.itemAtIndex(i);
                if (item && item.notifData === notifData) {
                    _removingHeight += item.nonAnimHeight + Theming.spacingSm;
                    break;
                }
            }
            for (var j = 0; j < popupModel.count; j++) {
                if (popupModel.get(j).notifData === notifData) {
                    popupModel.remove(j);
                    break;
                }
            }
            removalCleanupTimer.start();
        }

        target: MatusNotificationService
    }

    Timer {
        id: removalCleanupTimer

        interval: root._removalAnimDuration
        onTriggered: root._removingHeight = 0
    }

    Item {
        width: root.popupWidth + root._overshootBuffer
        height: root.implicitHeight

        ListView {
            id: popupList

            x: root._overshootBuffer
            width: root.popupWidth
            height: root.implicitHeight
            spacing: Theming.spacingSm
            clip: true
            interactive: false
            model: popupModel

            move: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Theming.durationMedium1
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.easingStandardDecel
                }

            }

            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Theming.durationMedium1
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.easingStandardDecel
                }

            }

            delegate: Item {
                id: popupWrapper

                required property var notifData
                required property int index
                readonly property alias nonAnimHeight: popupCard.nonAnimHeight

                implicitWidth: root.popupWidth
                implicitHeight: popupCard.implicitHeight
                ListView.onRemove: removeAnim.start()

                SequentialAnimation {
                    id: removeAnim

                    PropertyAction {
                        target: popupWrapper
                        property: "ListView.delayRemove"
                        value: true
                    }

                    PropertyAction {
                        target: popupWrapper
                        property: "enabled"
                        value: false
                    }

                    PropertyAction {
                        target: popupCard
                        property: "_exiting"
                        value: true
                    }

                    ParallelAnimation {
                        NumberAnimation {
                            target: popupCard
                            property: "x"
                            to: popupCard.x >= 0 ? root.popupWidth * 2 : -root.popupWidth * 2
                            duration: Theming.durationMedium1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.easingStandardAccel
                        }

                        NumberAnimation {
                            target: popupCard
                            property: "opacity"
                            to: 0
                            duration: Theming.durationMedium1
                        }

                    }

                    NumberAnimation {
                        target: popupWrapper
                        property: "implicitHeight"
                        to: 0
                        duration: Theming.durationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.easingStandardDecel
                    }

                    PropertyAction {
                        target: popupWrapper
                        property: "ListView.delayRemove"
                        value: false
                    }

                }

                NotificationPopup {
                    id: popupCard

                    notifData: popupWrapper.notifData
                    onDismissRequested: {
                        if (notifData)
                            MatusNotificationService.dismissPopup(notifData);

                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: Theming.durationMedium1
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.easingStandardDecel
                    }

                }

            }

        }

    }

}
