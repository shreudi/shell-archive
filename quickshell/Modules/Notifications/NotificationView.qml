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

// Shared notification center view: hosts the animated header (icon badge, tab title, live count,
// clear action, tab cycle) and the tab stack (active vs history) with empty state MaterialStateCookie.
FocusScope {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Model State ---
    property var notifModel: []
    property int activeTab: 0
    property int timeTick: 0

    // --- Signals ---
    signal closeRequested

    // --- Functions ---
    function syncModel() {
        var active = []
        var src = MatusNotificationService.notifications
        for (let i = 0; i < src.length; i++) {
            if (!src[i].closed)
                active.push(src[i])
        }
        root.notifModel = active
    }

    function setTab(idx) {
        if (idx === root.activeTab || tabStack.busy)
            return
        root.activeTab = idx
        if (idx === 1)
            tabStack.push(historyTab)
        else
            tabStack.pop()
    }

    function resetTab() {
        if (root.activeTab === 0)
            return
        root.activeTab = 0
        tabStack.pop(StackView.Immediate)
    }

    function resetEntrance() {
        headerTextAnim.reset()
    }

    function startEntrance() {
        headerTextAnim.start()
    }

    function refresh() {
        syncModel()
        timeTick++
    }

    onIsOpenChanged: {
        if (!isOpen)
            return
        refresh()
        resetEntrance()
        Qt.callLater(startEntrance)
    }

    onActiveTabChanged: headerBadge.triggerLeap()

    Component.onCompleted: {
        if (isOpen) {
            refresh()
            Qt.callLater(startEntrance)
        }
    }

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Escape) {
            root.closeRequested()
            event.accepted = true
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
            root.closeRequested()
        }

        function onNotificationAdded(notifData) {
            if (!notifData.closed)
                root.notifModel = [notifData].concat(root.notifModel)
        }

        function onNotificationRemoved(notifData) {
            var idx = root.notifModel.indexOf(notifData)
            if (idx >= 0) {
                const newList = root.notifModel.slice()
                newList.splice(idx, 1)
                root.notifModel = newList
            }
        }

        function onNotificationsChanged() {
            if (MatusNotificationService.notifications.length === 0)
                root.notifModel = []
        }

        target: MatusNotificationService
        enabled: root.isOpen
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Header: tinted icon badge + tab title + live count subtitle
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacing

            MatusIconButton {
                id: headerBadge

                Layout.alignment: Qt.AlignVCenter
                clickable: false
                buttonSize: Math.round(48 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeLg
                iconName: root.activeTab === 0 ? "notifications" : "history"
                bgColor: Theming.primaryContainer
                iconColor: Theming.primaryContainerOn
                restShape: MaterialShape.Shape.Cookie7Sided
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Theming.spacingXs

                MatusText {
                    id: headerTitle

                    text: root.activeTab === 0 ? "Notifications" : "History"
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    onTextChanged: {
                        if (root.isOpen && !headerTextAnim.running)
                            headerChangeAnim.restart()
                    }

                    PopAnim {
                        id: headerTextAnim

                        target: headerTitle
                        delayBase: 160
                    }

                    ParallelAnimation {
                        id: headerChangeAnim

                        NumberAnimation {
                            target: headerTitle
                            property: "opacity"
                            from: 0.2
                            to: 1.0
                            duration: MatusMotion.durationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastEffects
                        }

                        NumberAnimation {
                            target: headerTitle
                            property: "scale"
                            from: 0.92
                            to: 1.0
                            duration: MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveFastSpatial
                        }
                    }
                }

                MatusText {
                    text: root.activeTab === 0 ? MatusNotificationService.notificationCount + " active" : MatusNotificationService.historyCount + " entries"
                    size: Theming.fontSizeSmall
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
            }

            // Clear button
            MatusIconButton {
                Layout.alignment: Qt.AlignVCenter
                buttonSize: Math.round(34 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeLg
                iconName: "clear_all"
                restShape: MaterialShape.Shape.Square
                morphShape: MaterialShape.Shape.Slanted
                engage: MatusIconButton.Engage.Morph
                bgColor: Theming.primaryContainer
                iconColor: Theming.primaryContainerOn
                enabled: !tabStack.busy && (root.activeTab === 0 ? MatusNotificationService.notificationCount > 0 : MatusNotificationService.historyCount > 0)
                onClicked: {
                    if (root.activeTab === 1) {
                        MatusNotificationService.clearHistory()
                    } else {
                        root.notifModel = []
                        MatusNotificationService.clearAll()
                    }
                }
            }

            // Tab cycle button
            MatusIconButton {
                Layout.alignment: Qt.AlignVCenter
                buttonSize: Math.round(34 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeLg
                iconName: root.activeTab === 0 ? "history" : "arrow_back"
                restShape: MaterialShape.Shape.Circle
                morphShape: MaterialShape.Shape.Cookie6Sided
                engage: MatusIconButton.Engage.Morph
                bgColor: Theming.primaryContainer
                iconColor: Theming.primaryContainerOn
                enabled: !tabStack.busy
                onClicked: root.setTab(root.activeTab === 0 ? 1 : 0)
            }
        }

        // Animated tab stack (Active vs History)
        StackView {
            id: tabStack

            // --- Local State ---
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
                listModel: root.isOpen ? MatusNotificationService.historyList : []
                isHistory: true
                panelOpen: root.isOpen
                timeTick: root.timeTick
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
                return []

            var map = new Map()
            var order = []

            for (var i = 0; i < items.length; i++) {
                var n = items[i]
                if (!n || n.closed)
                    continue
                var key = (n.appName || n.desktopEntry || n.displayAppName || "System").trim()
                if (!key)
                    key = "System"

                var grp = map.get(key)
                if (!grp) {
                    grp = {
                        "groupKey": key,
                        "appName": (n.displayAppName || n.appName || key),
                        "appIcon": n.appIcon || "",
                        "latestTime": n.timestamp ?? n.createdAt ?? 0,
                        "isCritical": n.urgency === 2 || n.isCritical,
                        "notifications": []
                    }
                    map.set(key, grp)
                    order.push(grp)
                }

                grp.notifications.push(n)
                if (n.urgency === 2 || n.isCritical)
                    grp.isCritical = true

                var t = n.timestamp ?? n.createdAt ?? 0
                if (t > grp.latestTime)
                    grp.latestTime = t
            }

            return order
        }

        function resetEntrance() {
            emptyTitleAnim.reset()
            emptyCaptionAnim.reset()
        }

        function startEntrance() {
            emptyTitleAnim.start()
            emptyCaptionAnim.start()
        }

        width: tabStack.width
        height: tabStack.height
        color: "transparent"
        radius: Theming.radiusLg

        onVisibleChanged: {
            if (visible && panelOpen && empty) {
                emptyCookie.triggerLeap()
                resetEntrance()
                Qt.callLater(startEntrance)
            }
        }

        onPanelOpenChanged: {
            if (panelOpen && visible && empty)
                emptyLeapTimer.start()
        }

        onEmptyChanged: {
            if (empty && visible && panelOpen) {
                emptyCookie.triggerLeap()
                resetEntrance()
                Qt.callLater(startEntrance)
            }
        }

        transform: Translate {
            id: tabSlide
        }

        // Card list, hidden while empty
        Item {
            anchors.fill: parent
            visible: !tab.empty

            Flickable {
                id: notifFlickable

                anchors.fill: parent
                clip: true
                contentWidth: width
                contentHeight: notifColumn.implicitHeight
                layer.enabled: tab.panelOpen && tab.visible
                layer.effect: MatusFadeEffect {
                    view: notifFlickable
                }

                Column {
                    id: notifColumn

                    width: notifFlickable.width
                    spacing: Theming.spacing

                    // Slide cards smoothly when a group is dismissed or reordered
                    move: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: MatusMotion.durationMedium2
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandard
                        }
                    }

                    Repeater {
                        model: ScriptModel {
                            objectProp: "groupKey"
                            values: tab.groupedModel
                        }

                        delegate: NotificationGroupedCard {
                            width: notifColumn.width
                            panelOpen: tab.panelOpen
                            timeTick: tab.timeTick

                            onDismissGroupClicked: function (notifs) {
                                if (tab.isHistory) {
                                    var ids = []
                                    for (var i = 0; i < notifs.length; i++)
                                        ids.push(notifs[i].notifId)
                                    MatusNotificationService.removeFromHistoryBatch(ids)
                                } else {
                                    for (var j = 0; j < notifs.length; j++)
                                        MatusNotificationService.dismissNotification(notifs[j])
                                }
                            }

                            onDismissNotificationClicked: function (notif) {
                                if (tab.isHistory)
                                    MatusNotificationService.removeFromHistory(notif.notifId)
                                else
                                    MatusNotificationService.dismissNotification(notif)
                            }

                            onActionInvoked: {
                                MatusNotificationService.closeListRequested()
                            }

                            onLinkClicked: {
                                MatusNotificationService.closeListRequested()
                            }
                        }
                    }
                }

                ScrollBar.vertical: MatusScrollBar {
                    flickable: notifFlickable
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

                    shape: MaterialShape.Shape.SoftBurst
                    contentMode: MaterialStateCookie.ContentMode.IconOnly
                    iconName: tab.isHistory ? "history" : "notifications_off"
                    containerColor: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                    iconColor: Theming.withAlpha(Theming.surfaceOn, 0.7)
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
                    emptyCookie.triggerLeap()
                    tab.resetEntrance()
                    Qt.callLater(tab.startEntrance)
                }
            }
        }
    }
}
