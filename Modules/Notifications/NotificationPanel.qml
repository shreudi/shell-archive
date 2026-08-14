pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Visual

// Notification history popout: MatusBarPopout wrapper listing notifications
// with incremental model sync and empty state. Loaded warm inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen
    readonly property int panelWidth: 380

    // --- Panel Sizing ---
    readonly property int maxHeight: {
        if (!bar || !bar.screen)
            return 600;

        return Math.max(300, bar.screen.height - 80);
    }
    property real sessionMaxHeight: 500
    readonly property real contentHeight: Math.max(0, sessionMaxHeight - overlay.overshootBuffer)

    // --- Model State ---
    property var notifModel: []

    signal closeFinished

    function syncModel() {
        var active = [];
        var src = MatusNotificationService.notifications;
        for (let i = 0; i < src.length; i++) {
            if (!src[i].closed)
                active.push(src[i]);
        }
        root.notifModel = active;
    }

    function open() {
        if (!bar || isOpen)
            return;

        MatusLogger.log("Notif", "Opening notification panel");
        syncModel();
        sessionMaxHeight = Math.min(maxHeight, 600 + overlay.overshootBuffer);
        overlay.open();
    }

    function close() {
        MatusLogger.log("Notif", "Closing notification panel");
        overlay.close();
    }

    function toggle() {
        isOpen ? close() : open();
    }

    anchors.fill: parent

    // add some delay only for during open
    onIsOpenChanged: {
        if (isOpen && MatusNotificationService.notificationCount === 0)
            emptyLeapTimer.start();
    }

    Timer {
        id: emptyLeapTimer

        interval: 100
        onTriggered: {
            if (root.isOpen && MatusNotificationService.notificationCount === 0)
                emptyCookie.triggerLeap();
        }
    }

    Connections {
        function onCloseListRequested() {
            root.close();
        }

        target: MatusNotificationService
    }

    MatusBarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "notificationToggle"
        popupWidth: root.panelWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: root.contentHeight
        onCloseRequested: root.close()
        onCloseFinished: root.closeFinished()

        // Panel content: scrollable list, and empty state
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
                id: panelTitle

                Layout.fillWidth: true
                text: "Notifications" + (MatusNotificationService.notificationCount > 0 ? " (" + MatusNotificationService.notificationCount + ")" : "")
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarge
                font.variableAxes: Theming.fontAxesDemiBold
                visible: MatusNotificationService.notificationCount > 0
            }

            // Notification list + floating Clear All button
            Item {
                id: listContainer

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: MatusNotificationService.notificationCount > 0

                // Scrollable notification card list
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
                        values: root.notifModel
                    }

                    delegate: NotificationPanelCard {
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
                            duration: Theming.plainDurationMedium1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.plainEasingStandardAccel
                        }

                        NumberAnimation {
                            property: "height"
                            to: 0
                            duration: Theming.plainDurationShort4
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.plainEasingStandardAccel
                        }
                    }

                    displaced: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }

                        // make sure opacity is restored after displacement so that rapid
                        // notification add/remove doesn't leave the card invisible
                        NumberAnimation {
                            property: "opacity"
                            to: 1
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
                    }

                    Connections {
                        function onNotificationAdded(notifData) {
                            if (!notifData.closed)
                                root.notifModel = [notifData].concat(root.notifModel);
                        }

                        function onNotificationRemoved(notifData) {
                            var idx = root.notifModel.indexOf(notifData);
                            if (idx >= 0) {
                                const newList = root.notifModel.slice();
                                newList.splice(idx, 1);
                                root.notifModel = newList;
                            }
                        }

                        target: MatusNotificationService
                    }
                }

                // Floating Clear All action button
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
                        customColor: Theming.primary
                        customTextColor: Theming.primaryOn
                        onClicked: MatusNotificationService.clearAll()
                    }
                }
            }

            // Empty state with animated cookie icon and caption
            Item {
                id: emptyState

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.bottomMargin: Theming.spacingSm
                visible: MatusNotificationService.notificationCount === 0

                // when clearing so so visible changed immediately plays the anim
                onVisibleChanged: {
                    if (visible && root.isOpen)
                        emptyCookie.triggerLeap();
                }

                MaterialStateCookie {
                    id: emptyCookie

                    shapePreset: MaterialStateCookie.ShapePreset.Sunny
                    contentMode: MaterialStateCookie.ContentMode.IconOnly
                    iconName: "notifications_off"
                    verticalCenterOffset: -(Theming.spacingLg + Theming.spacingMd)
                }

                Column {
                    anchors.top: emptyCookie.bottom
                    anchors.topMargin: Theming.spacingLg
                    anchors.horizontalCenter: emptyCookie.horizontalCenter
                    spacing: Theming.spacingSm

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "No Notifications"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeLarge
                        font.variableAxes: Theming.fontAxesDemiBold
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "You're all caught up"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        opacity: Theming.opacityHint
                    }
                }
            }
        }
    }
}
