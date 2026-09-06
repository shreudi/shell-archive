pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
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

    signal closeFinished

    // --- Functions ---
    function syncModel() {
        var active = [];
        var src = MatusNotificationService.notifications;
        for (let i = 0; i < src.length; i++) {
            if (!src[i].closed)
                active.push(src[i]);
        }
        root.notifModel = active;
    }

    // Tab switch rides the StackView: push = History enters from the right,
    // pop = the live list returns from the left
    function setTab(idx) {
        if (idx === root.activeTab)
            return;

        root.activeTab = idx;
        if (idx === 1)
            tabStack.push(historyTab);
        else
            tabStack.pop();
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

    anchors.fill: parent

    // Refreshes relative "5m ago" timestamps on cards while open
    Timer {
        id: timeTickTimer

        interval: 30000
        repeat: true
        running: root.isOpen
        onTriggered: root.timeTick++
    }

    Connections {
        function onCloseListRequested() {
            root.close();
        }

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

    BarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "notificationToggle"
        popupWidth: root.panelWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: root.contentHeight
        onCloseRequested: root.close()
        onCloseFinished: root.closeFinished()

        // Panel content: header buttons + animated tab stack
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
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: MatusButton.Size.S
                    iconName: MatusNotificationService.dndEnabled ? "notifications_paused" : "notifications"
                    iconSize: Theming.iconSizeLg
                    showIcon: true
                    onClicked: MatusNotificationService.toggleDnd()
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
                    radius: Theming.radiusLg
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)

                    Text {
                        id: headerText

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: Math.round(2 * Theming.fontMultiplier) // optical centering for the font
                        text: root.activeTab === 0 ? "Notifications (" + MatusNotificationService.notificationCount + ")" : "History (" + MatusNotificationService.historyCount + ")"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    }
                }

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: MatusButton.Size.S
                    iconName: root.activeTab === 0 ? "history" : "arrow_back"
                    iconSize: Theming.iconSizeLg
                    onClicked: root.setTab(root.activeTab === 0 ? 1 : 0)
                }
            }

            // Tab stack. Pages are static Items so both stay warm between
            // switches (scroll positions kept, no delegate rebuild) and the
            // transitions can target them with SlideAnim — push always brings
            // History in from the right, pop returns the live list from the
            // left. External items are not auto-sized by StackView, so pages
            // bind their own size.
            StackView {
                id: tabStack

                // --- Local State ---
                readonly property real tabSlideOffset: Theming.spacingXl * 2

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: busy
                initialItem: liveTab

                // PropertyAction re-positions the slide channel so re-entering
                // after an interrupted/opposite transition stays idempotent
                pushEnter: Transition {
                    PropertyAction {
                        target: historyTab.slideTransform
                        property: "x"
                        value: tabStack.tabSlideOffset
                    }

                    SlideAnim {
                        target: historyTab
                        slide: historyTab.slideTransform
                        offset: tabStack.tabSlideOffset
                    }
                }

                pushExit: Transition {
                    ParallelAnimation {
                        NumberAnimation {
                            target: liveTab
                            property: "opacity"
                            from: 1
                            to: 0
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }

                        NumberAnimation {
                            target: liveTab.slideTransform
                            property: "x"
                            from: 0
                            to: -tabStack.tabSlideOffset
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.plainEasingStandardAccel
                        }
                    }
                }

                popEnter: Transition {
                    PropertyAction {
                        target: liveTab.slideTransform
                        property: "x"
                        value: -tabStack.tabSlideOffset
                    }

                    SlideAnim {
                        target: liveTab
                        slide: liveTab.slideTransform
                        offset: -tabStack.tabSlideOffset
                    }
                }

                popExit: Transition {
                    ParallelAnimation {
                        NumberAnimation {
                            target: historyTab
                            property: "opacity"
                            from: 1
                            to: 0
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }

                        NumberAnimation {
                            target: historyTab.slideTransform
                            property: "x"
                            from: 0
                            to: tabStack.tabSlideOffset
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.plainEasingStandardAccel
                        }
                    }
                }

                // Live notifications tab
                NotificationTab {
                    id: liveTab

                    listModel: root.notifModel
                    panelOpen: root.isOpen
                    timeTick: root.timeTick
                }

                // History tab — hidden until the first push; StackView then
                // manages visibility of former stack members itself
                NotificationTab {
                    id: historyTab

                    visible: false
                    listModel: MatusNotificationService.historyList
                    isHistory: true
                    panelOpen: root.isOpen
                    timeTick: root.timeTick
                }
            }
        }
    }

    // One notifications/history page: card list + floating clear button +
    // animated empty state. Owns its entrance lifecycle (leap timer, reset/
    // start) so the root only feeds it models and open state.
    component NotificationTab: Item {
        id: tab

        // --- Public API ---
        property var listModel: []
        property bool isHistory: false
        property bool panelOpen: false
        property int timeTick: 0
        readonly property alias slideTransform: tabSlide

        // --- Local State ---
        readonly property bool empty: tab.listModel.length === 0

        // --- Functions ---
        // Reset the empty-state texts to their pre-entrance state — the warm
        // loader keeps this popout alive between showings, so each entrance
        // (open on empty, tab activation, clearing the last notification)
        // must restart cleanly
        function resetEntrance() {
            emptyTitleAnim.reset();
            emptyCaptionAnim.reset();
        }

        function startEntrance() {
            emptyTitleAnim.start();
            emptyCaptionAnim.start();
        }

        // Tab activation: StackView flips the page visible — replay the
        // empty-state entrance when it lands empty while open
        onVisibleChanged: {
            if (visible && panelOpen && empty) {
                emptyCookie.triggerLeap();
                resetEntrance();
                Qt.callLater(startEntrance);
            }
        }

        onPanelOpenChanged: {
            if (panelOpen && visible && empty)
                emptyLeapTimer.start();
        }

        // Slide channel driven by the StackView tab transitions
        transform: Translate {
            id: tabSlide
        }

        width: tabStack.width
        height: tabStack.height

        // Card list + floating Clear button
        Item {
            anchors.fill: parent
            visible: !tab.empty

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
                    values: tab.listModel
                }

                delegate: NotificationPanelCard {
                    width: ListView.view.width
                    panelOpen: tab.panelOpen
                    timeTick: tab.timeTick
                    onDismissClicked: {
                        if (tab.isHistory)
                            MatusNotificationService.removeFromHistory(notifData.notifId);
                        else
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
            }

            // Floating Clear action — tab-aware (live list vs history)
            MatusButton {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Theming.spacingLg
                z: 10
                iconName: "clear_all"
                iconSize: Theming.iconSizeLg
                text: tab.isHistory ? "Clear History" : "Clear All"
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                onClicked: {
                    if (tab.isHistory)
                        MatusNotificationService.clearHistory();
                    else
                        MatusNotificationService.clearAll();
                }
            }
        }

        // Empty state with animated cookie icon and caption
        Rectangle {
            anchors.fill: parent
            visible: tab.empty
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
            radius: Theming.radiusLg

            // when clearing so visible changed immediately plays the anim
            onVisibleChanged: {
                if (visible && tab.panelOpen) {
                    emptyCookie.triggerLeap();
                    tab.resetEntrance();
                    Qt.callLater(tab.startEntrance);
                }
            }

            Item {
                anchors.fill: parent
                anchors.bottomMargin: Math.round(40 * Theming.paddingMultiplier)

                MaterialStateCookie {
                    id: emptyCookie

                    shapePreset: MaterialStateCookie.ShapePreset.Sunny
                    contentMode: MaterialStateCookie.ContentMode.IconOnly
                    iconName: tab.isHistory ? "history" : "notifications_off"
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
                        text: tab.isHistory ? "No History" : "No Notifications"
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
                        text: tab.isHistory ? "Nothing here yet" : "You're all caught up"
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

        // Empty-state cookie leap needs some delay to let the open animation land first
        Timer {
            id: emptyLeapTimer

            interval: 100
            onTriggered: {
                if (tab.visible && tab.panelOpen && tab.empty) {
                    emptyCookie.triggerLeap();
                    tab.resetEntrance();
                    Qt.callLater(tab.startEntrance);
                }
            }
        }
    }
}
