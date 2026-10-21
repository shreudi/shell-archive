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
import qs.Modules.Bar.Popout.Notifications

// Dashboard notifications view: full-width notification center card using
// StackView transitions between Active Notifications and History, controlled
// by a unified bottom bar (clear current tab, live counters, and history toggle).
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Local State ---
    property var notifModel: []
    property int activeTab: 0
    property int timeTick: 0

    // --- Signals ---
    signal focusRequested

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

    implicitWidth: Math.round(500 * Theming.paddingMultiplier)
    implicitHeight: Math.round(440 * Theming.paddingMultiplier)
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    onIsOpenChanged: {
        if (!isOpen)
            return;
        syncModel();
        timeTick++;
        setTab(0);
    }

    Component.onCompleted: {
        if (isOpen) {
            syncModel();
            timeTick++;
        }
    }

    // Refreshes relative timestamps while open
    Timer {
        id: timeTickTimer

        interval: 30000
        repeat: true
        running: root.isOpen
        onTriggered: root.timeTick++
    }

    Connections {
        function onCloseListRequested() {
            root.focusRequested();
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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd

        // Animated tab stack (Active vs History)
        StackView {
            id: tabStack

            readonly property real tabSlideOffset: Theming.spacingXl * 2

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: busy
            initialItem: liveTab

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

            // History tab hidden until pushed
            NotificationTab {
                id: historyTab

                visible: false
                listModel: MatusNotificationService.historyList
                isHistory: true
                panelOpen: root.isOpen
                timeTick: root.timeTick
            }
        }

        // Unified bottom control bar (identical to NotificationPanel.qml)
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
                customTextColor: Theming.primaryContainerOn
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

                MatusText {
                    id: notifCountText

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.activeTab === 0 ? "Notifications (" + MatusNotificationService.notificationCount + ")" : "History (" + MatusNotificationService.historyCount + ")"
                    color: Theming.primaryContainerOn
                    size: 14 * Theming.fontMultiplier
                    weight: MatusText.Weight.DemiBold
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
                customTextColor: Theming.primaryContainerOn
                onClicked: root.setTab(root.activeTab === 0 ? 1 : 0)
            }
        }
    }

    // One notifications/history page: card list + animated empty state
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

        function resetEntrance() {
            emptyTitleAnim.reset();
            emptyCaptionAnim.reset();
        }

        function startEntrance() {
            emptyTitleAnim.start();
            emptyCaptionAnim.start();
        }

        width: tabStack.width
        height: tabStack.height
        color: "transparent"
        radius: Theming.radiusLg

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

        transform: Translate {
            id: tabSlide
        }

        // Card list, hidden while empty
        Item {
            anchors.fill: parent
            visible: !tab.empty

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

                    NumberAnimation {
                        property: "opacity"
                        to: 1
                        duration: MatusMotion.durationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastEffects
                    }
                }

                ScrollBar.vertical: MatusScrollBar {
                    flickable: notifListView
                }
            }
        }

        // Empty state with animated cookie icon and caption
        Item {
            anchors.fill: parent
            visible: tab.empty

            Item {
                anchors.fill: parent
                anchors.bottomMargin: Math.round(10 * Theming.paddingMultiplier)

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

                    MatusText {
                        id: emptyTitle

                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.isHistory ? "No History" : "No Notifications"
                        size: Theming.fontSizeLarger
                        axes: ({
                                "wght": 800,
                                "wdth": 100
                            })

                        PopAnim {
                            id: emptyTitleAnim

                            target: emptyTitle
                            delayBase: 160
                        }
                    }

                    MatusText {
                        id: emptyCaption

                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.isHistory ? "Nothing here yet" : "You're all caught up"
                        color: Theming.surfaceOn
                        size: Theming.fontSizeSmallie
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
