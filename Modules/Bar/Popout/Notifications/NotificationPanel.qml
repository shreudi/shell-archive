pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Modules.Bar.Popout

// Notification history popout: BarPopout wrapper listing notifications
// with incremental model sync and empty state. Loaded warm inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Panel Sizing ---
    readonly property int panelWidth: 400
    readonly property int maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - 80)
    property real sessionMaxHeight: 500
    readonly property real contentHeight: Math.max(0, sessionMaxHeight - overlay.overshootBuffer)

    // --- Model State ---
    property var notifModel: []
    property int activeTab: 0
    property int timeTick: 0

    readonly property bool tabEmpty: root.activeTab === 0 ? MatusNotificationService.notificationCount === 0 : MatusNotificationService.historyCount === 0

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
        timeTick++;
        overlay.open();
    }

    function close() {
        MatusLogger.log("Notif", "Closing notification panel");
        overlay.close();
    }

    function toggle() {
        isOpen ? close() : open();
    }

    // Reset the empty-state texts to their pre-entrance state — the warm
    // loader keeps this popout alive between opens, so each showing (open on
    // empty, or clearing the last notification) must restart cleanly
    function resetEntrance() {
        emptyTitleAnim.reset();
        emptyCaptionAnim.reset();
    }

    function startEntrance() {
        emptyTitleAnim.start();
        emptyCaptionAnim.start();
    }

    anchors.fill: parent

    // Empty-state cookie leap needs some delay to let the open animation land first
    onIsOpenChanged: {
        if (isOpen && root.tabEmpty)
            emptyLeapTimer.start();
    }

    // Refreshes relative "5m ago" timestamps on history cards while open
    Timer {
        id: timeTickTimer

        interval: 30000
        repeat: true
        running: root.isOpen
        onTriggered: root.timeTick++
    }

    Timer {
        id: emptyLeapTimer

        interval: 100
        onTriggered: {
            if (root.isOpen && root.tabEmpty) {
                emptyCookie.triggerLeap();
                root.resetEntrance();
                Qt.callLater(root.startEntrance);
            }
        }
    }

    Connections {
        function onCloseListRequested() {
            root.close();
        }

        target: MatusNotificationService
    }

    BarPopout {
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

            // Header buttons
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theming.spacingSm

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: MatusButton.Size.S
                    iconName: MatusNotificationService.dndEnabled ? "notifications_paused" : "notifications"
                    iconSize: Theming.iconSizeLg
                    showIcon: true
                    onClicked: MatusNotificationService.toggleDnd()
                }

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    textAlignment: Text.AlignHCenter
                    size: MatusButton.Size.S
                    text: root.activeTab === 0 ? "Notifications (" + MatusNotificationService.notificationCount + ")" : "History (" + MatusNotificationService.historyCount + ")"
                    //onClicked: root.activeTab === 0 ? root.activeTab = 1 : root.activeTab = 0
                    active: false
                }

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: MatusButton.Size.S
                    iconName: root.activeTab === 0 ? "history" : "arrow_back"
                    iconSize: Theming.iconSizeLg
                    onClicked: root.activeTab === 0 ? root.activeTab = 1 : root.activeTab = 0
                }
            }

            // Notification list + floating Clear All button
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.tabEmpty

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
                        values: root.activeTab === 0 ? root.notifModel : MatusNotificationService.historyList
                    }

                    delegate: NotificationPanelCard {
                        width: ListView.view.width
                        panelOpen: root.isOpen
                        timeTick: root.timeTick
                        onDismissClicked: {
                            if (root.activeTab === 0)
                                MatusNotificationService.dismissNotification(notifData);
                            else
                                MatusNotificationService.removeFromHistory(notifData.notifId);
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

                // Floating Clear action — tab-aware (live list vs history)
                MatusButton {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theming.spacingLg
                    z: 10
                    iconName: "clear_all"
                    iconSize: Theming.iconSizeLg
                    text: root.activeTab === 0 ? "Clear All" : "Clear History"
                    customColor: Theming.primary
                    customTextColor: Theming.primaryOn
                    onClicked: {
                        if (root.activeTab === 0)
                            MatusNotificationService.clearAll();
                        else
                            MatusNotificationService.clearHistory();
                    }
                }
            }

            // Empty state with animated cookie icon and caption
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.bottomMargin: Theming.spacingLg
                visible: root.tabEmpty

                // when clearing so so visible changed immediately plays the anim
                onVisibleChanged: {
                    if (visible && root.isOpen) {
                        emptyCookie.triggerLeap();
                        root.resetEntrance();
                        Qt.callLater(root.startEntrance);
                    }
                }

                MaterialStateCookie {
                    id: emptyCookie

                    shapePreset: MaterialStateCookie.ShapePreset.Sunny
                    contentMode: MaterialStateCookie.ContentMode.IconOnly
                    iconName: root.activeTab === 0 ? "notifications_off" : "history"
                    verticalCenterOffset: -(Theming.spacingLg + Theming.spacingMd)
                }

                Column {
                    anchors.top: emptyCookie.bottom
                    anchors.topMargin: Theming.spacingLg
                    anchors.horizontalCenter: emptyCookie.horizontalCenter
                    spacing: Theming.spacingSm

                    Text {
                        id: emptyTitle

                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.activeTab === 0 ? "No Notifications" : "No History"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeLarger
                        // wght 800 — same maximum-bold axes as the dashboard clock digits
                        font.variableAxes: ({
                                "wght": 800,
                                "wdth": 100
                            })

                        PopAnim {
                            id: emptyTitleAnim

                            target: emptyTitle
                            delayBase: 160
                        }
                    }

                    Text {
                        id: emptyCaption

                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.activeTab === 0 ? "You're all caught up" : "Nothing here yet"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        opacity: Theming.opacityHint

                        transform: Translate {
                            id: emptyCaptionTranslate

                            x: Math.round(20 * Theming.fontMultiplier)
                        }

                        SlideAnim {
                            id: emptyCaptionAnim

                            target: emptyCaption
                            slide: emptyCaptionTranslate
                            offset: Math.round(20 * Theming.fontMultiplier)
                            delayBase: 220
                        }
                    }
                }
            }
        }
    }
}
