import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    readonly property int panelWidth: 380
    readonly property int panelPadding: 14
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - 80);
    }
    property real _sessionMaxHeight: 500

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("Notif", "Opening notification list");
        listWindow.screen = screen;
        bgWindow.screen = screen;
        const pX = screen.width - panelWidth - Theming.barPadding - root._overshootBuffer;
        const pY = barWindow.implicitHeight + Theming.barPadding * 2;
        listWindow.WlrLayershell.margins.left = pX;
        listWindow.WlrLayershell.margins.top = pY;
        _sessionMaxHeight = Math.min(_maxHeight, 600);
        bgWindow.visible = true;
        listWindow.visible = true;
        isOpen = true;
    }

    function close() {
        MatusLogger.log("Notif", "Closing notification list");
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        listWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            listWindow.visible = false;
        });
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            listWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    Connections {
        function onCloseListRequested() {
            root.close();
        }

        target: MatusNotificationService
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:notification-list:bg"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

    }

    PanelWindow {
        id: listWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:notification-list"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: listWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.panelWidth + root._overshootBuffer
        implicitHeight: root._sessionMaxHeight

        anchors {
            left: true
            top: true
        }

        Item {
            width: root.panelWidth + root._overshootBuffer
            height: root._sessionMaxHeight

            Rectangle {
                id: contentRect

                x: root._overshootBuffer
                width: root.panelWidth
                height: root._sessionMaxHeight
                radius: Theming.radiusLg
                color: Theming.surfaceContainer
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.TopRight
                y: panelAnim.panelOffsetY
                layer.enabled: true
                layer.smooth: true
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                ColumnLayout {
                    id: panelLayout

                    anchors.fill: parent
                    anchors.margins: root.panelPadding
                    spacing: Theming.spacingMd

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        Text {
                            Layout.fillWidth: true
                            text: "Notifications"
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeLg
                            font.bold: true
                        }

                        Rectangle {
                            visible: MatusNotificationService.notificationCount > 0
                            height: Theming.rowHeightSlim * 0.6
                            radius: Theming.radiusPill
                            color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                            implicitWidth: countText.implicitWidth + Theming.spacingMd * 2

                            Text {
                                id: countText

                                anchors.centerIn: parent
                                text: MatusNotificationService.notificationCount
                                color: Theming.primary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm
                                font.weight: Font.Medium
                            }

                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: "delete_sweep"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSize
                            visible: MatusNotificationService.notificationCount > 0

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: MatusNotificationService.clearAll()
                            }

                        }

                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theming.outlineVariant
                    }

                    Item {
                        id: listContainer

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: MatusNotificationService.notificationCount > 0

                        ListView {
                            id: notifListView

                            anchors.fill: parent
                            spacing: Theming.spacingSm
                            clip: true
                            model: {
                                var active = [];
                                var src = MatusNotificationService.notifications;
                                for (var i = 0; i < src.length; i++) {
                                    if (src[i] && !src[i].closed)
                                        active.push(src[i]);

                                }
                                return active;
                            }

                            delegate: NotificationListCard {
                                width: ListView.view.width
                                onDismissClicked: {
                                    MatusNotificationService.dismissNotification(notifData);
                                    MatusNotificationService.closeListRequested();
                                }
                                onActionInvoked: {
                                    MatusNotificationService.closeListRequested();
                                }
                                onLinkClicked: {
                                    MatusNotificationService.closeListRequested();
                                }
                            }

                            remove: Transition {
                                NumberAnimation {
                                    property: "opacity"
                                    to: 0
                                    duration: Theming.durationShort3
                                }

                                NumberAnimation {
                                    property: "height"
                                    to: 0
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
                                font.pixelSize: Theming.iconSizeXl
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "No notifications"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
                            }

                        }

                    }

                }

            }

            MouseArea {
                anchors.top: contentRect.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: root.close()
            }

        }

    }

}
