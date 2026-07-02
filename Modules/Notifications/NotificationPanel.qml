pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Overlays

Item {
    id: root

    property var barWindow: null
    property alias isOpen: overlay.isOpen
    readonly property int panelWidth: 380
    readonly property int _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - 80);
    }
    property real _sessionMaxHeight: 500
    readonly property real _contentHeight: Math.max(0, _sessionMaxHeight - overlay._overshootBuffer)
    property var _notifModel: []

    function _syncModel() {
        var active = [];
        var src = MatusNotificationService.notifications;
        for (let i = 0; i < src.length; i++) {
            if (!src[i].closed)
                active.push(src[i]);
        }
        root._notifModel = active;
    }

    function open() {
        if (!barWindow || isOpen)
            return;

        MatusLogger.log("Notif", "Opening notification panel");
        _syncModel();
        _sessionMaxHeight = Math.min(_maxHeight, 600 + overlay._overshootBuffer);
        overlay.open();
    }

    function close() {
        MatusLogger.log("Notif", "Closing notification panel");
        overlay.close();
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Connections {
        function onCloseListRequested() {
            root.close();
        }

        target: MatusNotificationService
    }

    MatusAnchoredOverlay {
        id: overlay

        barWindow: root.barWindow
        toggleWidgetId: "notificationToggle"
        popupWidth: root.panelWidth
        popupHeight: root._sessionMaxHeight
        contentHeight: root._contentHeight
        windowNamespace: "matushell:notifpanel"
        bgNamespace: "matushell:notifpanel:bg"
        onCloseRequested: root.close()

        ColumnLayout {
            id: panelLayout

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingMd
            focus: true
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                }
            }

            Text {
                text: "Notifications"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarger
                font.variableAxes: Theming.fontAxesDemiBold
                Layout.fillWidth: true
            }

            Item {
                id: listContainer

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: MatusNotificationService.notificationCount > 0

                ListView {
                    id: notifListView

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    spacing: Theming.spacing
                    clip: true
                    model: ScriptModel {
                        objectProp: "notifId"
                        values: root._notifModel
                    }

                    delegate: NotificationCard {
                        width: ListView.view.width
                        panelOpen: root.isOpen
                        onDismissClicked: {
                            MatusNotificationService.dismissNotification(notifData);
                        }
                        onActionInvoked: {
                            MatusNotificationService.closeListRequested();
                        }
                        onLinkClicked: {
                            MatusNotificationService.closeListRequested();
                        }
                    }

                    add: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }

                        NumberAnimation {
                            property: "height"
                            from: 0
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }
                    }

                    remove: Transition {
                        NumberAnimation {
                            property: "opacity"
                            to: 0
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }

                        NumberAnimation {
                            property: "height"
                            to: 0
                            duration: Theming.plainDurationShort4
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
                    }

                    displaced: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }
                    }

                    Connections {
                        function onNotificationAdded(notifData) {
                            if (!notifData.closed)
                                root._notifModel = [notifData].concat(root._notifModel);
                        }

                        function onNotificationRemoved(notifData) {
                            var idx = root._notifModel.indexOf(notifData);
                            if (idx >= 0) {
                                const newList = root._notifModel.slice();
                                newList.splice(idx, 1);
                                root._notifModel = newList;
                            }
                        }

                        target: MatusNotificationService
                    }
                }

                Row {
                    id: fabOverlay

                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theming.spacingLg
                    spacing: Theming.spacingMd
                    z: 10

                    MatusButton {
                        iconName: "clear_all"
                        iconSize: Theming.iconSizeLg
                        text: "Clear All"
                        onClicked: MatusNotificationService.clearAll()
                    }
                }
            }

            Item {
                id: emptyState

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: MatusNotificationService.notificationCount === 0

                Column {
                    anchors.centerIn: parent
                    spacing: Theming.spacingMd

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "notifications_off"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.iconSizeXXl
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "No notifications"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                    }
                }
            }
        }
    }
}
