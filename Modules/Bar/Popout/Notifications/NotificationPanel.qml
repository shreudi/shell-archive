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
import qs.Components.Visual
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

    function resetEntrance() {
        headerTextAnim.reset();
    }

    function startEntrance() {
        headerTextAnim.start();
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
    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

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

        function onNotificationsChanged() {
            if (MatusNotificationService.notifications.length === 0)
                root.notifModel = [];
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
        onCloseFinished: {
            root.setTab(0);
            root.closeFinished();
        }

        // Panel content: animated tab stack + bottom buttons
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

            // Tab stack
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
                            duration: MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastEffects
                        }

                        NumberAnimation {
                            target: liveTab.slideTransform
                            property: "x"
                            from: 0
                            to: -tabStack.tabSlideOffset
                            duration: MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandardAccel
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
                            duration: MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastEffects
                        }

                        NumberAnimation {
                            target: historyTab.slideTransform
                            property: "x"
                            from: 0
                            to: tabStack.tabSlideOffset
                            duration: MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandardAccel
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

                // History tab hidden until the first push, StackView then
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

            // Bottom buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: MatusButton.Size.S
                    iconName: "clear_all"
                    iconSize: Theming.iconSizeLg
                    showIcon: true
                    customColor: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)
                    onClicked: {
                        if (root.activeTab === 1) {
                            MatusNotificationService.clearHistory();
                        } else {
                            root.notifModel = [];
                            MatusNotificationService.clearAll();
                        }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    color: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)
                    radius: Theming.radiusLg
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)

                    Text {
                        id: notifCountText

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.activeTab === 0 ? "Notifications (" + MatusNotificationService.notificationCount + ")" : "History (" + MatusNotificationService.historyCount + ")"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: 14 * Theming.fontMultiplier // for some reason 14 best so its centered
                        font.variableAxes: Theming.fontAxesDemiBold
                        onTextChanged: {
                            if (root.isOpen && !headerTextAnim.running)
                                headerChangeAnim.restart();
                        }

                        PopAnim {
                            id: headerTextAnim

                            target: notifCountText
                            delayBase: 160
                        }

                        ParallelAnimation {
                            id: headerChangeAnim

                            NumberAnimation {
                                target: notifCountText
                                property: "opacity"
                                from: 0.2
                                to: 1.0
                                duration: MatusMotion.durationFastEffects
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveFastEffects
                            }

                            NumberAnimation {
                                target: notifCountText
                                property: "scale"
                                from: 0.92
                                to: 1.0
                                duration: MatusMotion.durationFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveFastSpatial
                            }
                        }
                    }
                }

                MatusButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: MatusButton.Size.S
                    iconName: root.activeTab === 0 ? "history" : "arrow_back"
                    iconSize: Theming.iconSizeLg
                    customColor: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)
                    onClicked: root.setTab(root.activeTab === 0 ? 1 : 0)
                }
            }
        }
    }

    // One notifications/history page: card list + clear button +
    // animated empty state.
    component NotificationTab: Rectangle {
        id: tab

        // --- Public API ---
        property var listModel: []
        property bool isHistory: false
        property bool panelOpen: false
        property int timeTick: 0
        readonly property alias slideTransform: tabSlide

        // --- Local State ---
        readonly property var groupedModel: tab.groupList(tab.listModel)
        readonly property bool empty: tab.groupedModel.length === 0

        // --- Functions ---
        function groupList(items) {
            if (!items || items.length === 0)
                return [];

            var map = new Map();
            var order = [];

            for (var i = 0; i < items.length; i++) {
                var n = items[i];
                if (!n || n.closed)
                    continue;

                var key = (n.appName || n.desktopEntry || n.displayAppName || "System").trim();
                if (!key)
                    key = "System";

                var grp = map.get(key);
                if (!grp) {
                    grp = {
                        "groupKey": key,
                        "appName": (n.displayAppName || n.appName || key),
                        "appIcon": n.appIcon || "",
                        "latestTime": n.timestamp ?? n.createdAt ?? 0,
                        "isCritical": n.urgency === 2 || n.isCritical,
                        "notifications": []
                    };
                    map.set(key, grp);
                    order.push(grp);
                }

                grp.notifications.push(n);
                if (n.urgency === 2 || n.isCritical)
                    grp.isCritical = true;

                var t = n.timestamp ?? n.createdAt ?? 0;
                if (t > grp.latestTime)
                    grp.latestTime = t;
            }

            return order;
        }

        // Reset the empty-state texts on open so it replays the anim
        function resetEntrance() {
            emptyTitleAnim.reset();
            emptyCaptionAnim.reset();
        }

        function startEntrance() {
            emptyTitleAnim.start();
            emptyCaptionAnim.start();
        }

        // Tab activation: StackView flips the page visible replay the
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

        onEmptyChanged: {
            if (empty && visible && panelOpen) {
                emptyCookie.triggerLeap();
                resetEntrance();
                Qt.callLater(startEntrance);
            }
        }

        // Slide channel driven by the StackView tab transitions
        transform: Translate {
            id: tabSlide
        }

        width: tabStack.width
        height: tabStack.height
        color: "transparent"
        radius: Theming.radiusLg
        clip: true

        // Card list, hidden while empty
        Item {
            anchors.fill: parent
            visible: !tab.empty

            // Scrollable notification card list
            ListView {
                id: notifListView

                anchors.fill: parent
                spacing: Theming.spacing
                clip: true
                layer.enabled: true
                layer.effect: MatusFadeEffect {
                    view: notifListView
                }
                model: ScriptModel {
                    objectProp: "groupKey"
                    values: tab.groupedModel
                }

                delegate: NotificationPanelCard {
                    width: ListView.view.width
                    panelOpen: tab.panelOpen
                    timeTick: tab.timeTick
                    isHistory: tab.isHistory
                    onDismissGroupClicked: function (notifs) {
                        if (tab.isHistory) {
                            var ids = [];
                            for (var i = 0; i < notifs.length; i++)
                                ids.push(notifs[i].notifId);
                            MatusNotificationService.removeFromHistoryBatch(ids);
                        } else {
                            for (var j = 0; j < notifs.length; j++)
                                MatusNotificationService.dismissNotification(notifs[j]);
                        }
                    }
                    onDismissNotificationClicked: function (notif) {
                        if (tab.isHistory)
                            MatusNotificationService.removeFromHistory(notif.notifId);
                        else
                            MatusNotificationService.dismissNotification(notif);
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
                        duration: MatusMotion.durationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastEffects
                    }

                    NumberAnimation {
                        property: "height"
                        from: 0
                        duration: MatusMotion.durationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastSpatial
                    }
                }

                remove: Transition {
                    NumberAnimation {
                        property: "opacity"
                        to: 0
                        duration: MatusMotion.durationMedium1
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveStandardAccel
                    }

                    NumberAnimation {
                        property: "height"
                        to: 0
                        duration: MatusMotion.durationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveStandardAccel
                    }
                }

                displaced: Transition {
                    NumberAnimation {
                        property: "y"
                        duration: MatusMotion.durationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastSpatial
                    }

                    // make sure opacity is restored after displacement so that rapid
                    // notification add/remove doesn't leave the card invisible
                    NumberAnimation {
                        property: "opacity"
                        to: 1
                        duration: MatusMotion.durationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastEffects
                    }
                }
            }
        }

        // Empty state with animated cookie icon and caption
        Item {
            anchors.fill: parent
            visible: tab.empty

            Item {
                anchors.fill: parent
                anchors.bottomMargin: Math.round(10 * Theming.paddingMultiplier) // only move up slightly to make it centered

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
                        font.pixelSize: Theming.fontSizeSmallie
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
