pragma ComponentBehavior: Bound

import "MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Notifications.Components

// Grouped notification card: hosts one or more notifications for a single app
Item {
    id: root

    required property var modelData
    readonly property var groupData: modelData || null
    readonly property var notifications: (groupData && groupData.notifications) ? groupData.notifications : []
    readonly property int notificationCount: notifications.length
    readonly property var latestNotif: notificationCount > 0 ? notifications[0] : null
    readonly property bool isCritical: groupData ? !!groupData.isCritical : false
    readonly property real latestTime: groupData ? (groupData.latestTime ?? 0) : 0

    // Bumped by the panel every 30s so relative timestamps re-render
    property real timeTick: 0
    property bool panelOpen: true
    property bool _expanded: false
    property bool _animateHeight: false

    property real _groupSwipeX: 0
    readonly property real groupSwipeThreshold: width * 0.35
    // Expanded groups render at most this many newest entries: a multi-thousand-entry
    // group must not bulk-instantiate its whole delegate tree at once (performance.md §12)
    readonly property int _renderCap: 100
    // Entries actually instantiated in the inner list. Held at the pre-collapse count
    // while the morph animation runs so exiting cards shrink instead of vanishing,
    // then trimmed by expandTimer once the height animation is done.
    property int _renderedCount: 2
    readonly property int visibleCount: Math.min(_expanded || notificationCount <= 2 ? notificationCount : 2, _renderCap)

    signal dismissGroupClicked(var notifications)
    signal dismissNotificationClicked(var notifData)
    signal actionInvoked
    signal linkClicked

    function _startGroupExit(left) {
        if (left === undefined)
            left = _groupSwipeX < 0
        groupExitAnim.leftExit = left
        groupExitAnim.start()
    }

    // Presence of an inner card as an edge neighbor: 1 = firmly sharing an
    // edge, 0 = gone or still growing in after a removal reflow
    function _itemPresence(idx) {
        // Resolve delegates by their `presence` marker instead of raw children
        // indexing: the Repeater's own slot in itemsColumn.children shifts around
        // depending on how the engine stacked model inserts
        var seen = -1
        for (var i = 0; i < itemsColumn.children.length; i++) {
            var n = itemsColumn.children[i]
            if (n && n.presence !== undefined) {
                seen++
                if (seen === idx)
                    return n.presence
            }
        }
        return 0
    }

    width: parent ? parent.width : 0
    implicitHeight: contentCard.height
    height: implicitHeight
    clip: true

    onPanelOpenChanged: {
        if (!panelOpen)
            _expanded = false
    }

    on_ExpandedChanged: {
        // Expanding sizes the list to the render cap immediately.
        // Collapsing leaves _renderedCount as-is so every currently-rendered card
        // stays alive through the shrink animation; expandTimer trims it afterwards.
        if (root._expanded)
            _renderedCount = Math.min(root.notificationCount, root._renderCap)
        _animateHeight = true
        expandTimer.restart()
    }

    onGroupDataChanged: {
        _groupSwipeX = 0
        contentCard.opacity = 1.0
        // Grow the render window when new notifications arrive while expanded,
        // so the connected-card seam stays intact (capped at _renderCap)
        if (root._expanded)
            _renderedCount = Math.min(root.notificationCount, root._renderCap)
    }

    Timer {
        id: expandTimer

        interval: 350
        onTriggered: {
            root._animateHeight = false
            // Collapse animation done: drop the hidden cards beyond the 2-card preview
            if (!root._expanded)
                root._renderedCount = Math.min(root.notificationCount, 2)
        }
    }

    // Group background card slides on group swipe, fades on exit
    Rectangle {
        id: contentCard

        x: root._groupSwipeX
        width: root.width
        implicitHeight: groupColumn.implicitHeight + Theming.panelPaddingSm * 2
        height: implicitHeight
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        Behavior on height {
            enabled: root._animateHeight

            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
        }

        Column {
            id: groupColumn

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.panelPaddingSm
            spacing: Theming.spacingSm

            // Keep the footer pill glued to the list while it reflows
            move: Transition {
                NumberAnimation {
                    property: "y"
                    duration: MatusMotion.durationMedium2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandard
                }
            }

            // Group header
            Item {
                id: groupHeader

                width: parent.width
                implicitHeight: headerLayout.implicitHeight
                height: implicitHeight

                DragHandler {
                    id: groupSwipeHandler

                    target: null
                    xAxis.enabled: true
                    yAxis.enabled: false
                    onActiveChanged: {
                        if (!active) {
                            if (Math.abs(root._groupSwipeX) > root.groupSwipeThreshold)
                                root._startGroupExit(root._groupSwipeX < 0)
                            else
                                groupSnapBackAnim.start()
                        }
                    }
                    onTranslationChanged: root._groupSwipeX = translation.x
                }

                RowLayout {
                    id: headerLayout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theming.spacing

                    NotificationIcon {
                        Layout.alignment: Qt.AlignVCenter
                        notifData: root.latestNotif
                        isCritical: root.isCritical
                        squircle: true
                    }

                    // Metadata text column: App name + relative timestamp
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            MatusText {
                                text: root.groupData ? root.groupData.appName : ""
                                color: Theming.primary
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.DemiBold
                                elide: Text.ElideRight
                            }

                            MatusText {
                                text: "\u00B7"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                size: Theming.fontSizeSmall
                            }

                            MatusText {
                                text: {
                                    root.timeTick
                                    return MatusNotificationService.relativeTime(root.latestTime)
                                }
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                size: Theming.fontSizeSmall
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Count badge
                    NotificationGroupButton {
                        id: countBadge

                        visible: root.notificationCount > 1
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "expand_more"
                        text: root.notificationCount.toString()
                        rotated: root._expanded
                        onClicked: root._expanded = !root._expanded
                    }

                    // Clear group / dismiss button
                    NotificationGroupButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "close"
                        onClicked: root._startGroupExit(false)
                    }
                }
            }

            // Notifications list
            Column {
                id: itemsColumn

                width: parent.width
                spacing: Theming.spacingSm

                // Slide remaining cards into place when a sibling leaves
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
                        objectProp: "notifId"
                        values: root.notifications.slice(0, root._renderedCount)
                    }

                    delegate: NotificationItemDelegate {
                        required property var modelData
                        required property int index

                        width: itemsColumn.width
                        notifData: modelData
                        itemIndex: index
                        isSingle: root.notificationCount === 1
                        timeTick: root.timeTick
                        onDismissClicked: function (data) {
                            root.dismissNotificationClicked(data)
                        }
                        onActionInvoked: root.actionInvoked()
                        onLinkClicked: root.linkClicked()
                    }
                }
            }

            // Expand/collapse footer segment, last connected segment
            NotificationConnectedCard {
                id: footerSegment

                width: parent.width
                implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                height: implicitHeight
                visible: root.notificationCount > 2
                topFree: root.visibleCount > 0 ? 1 - root._itemPresence(root.visibleCount - 1) : 1
                bottomFree: 1.0
                customColor: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                scale: footerArea.containsPress ? 0.98 : (footerArea.containsMouse ? 1.015 : 1.0)
                transformOrigin: Item.Center

                transform: Translate {
                    y: footerArea.containsPress ? Math.round(0.8 * Theming.paddingMultiplier) : (footerArea.containsMouse ? Math.round(-1 * Theming.paddingMultiplier) : 0)

                    Behavior on y {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                // Hover/press state layer, corners track the connected segment
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: footerSegment.topLeftRadius
                    topRightRadius: footerSegment.topRightRadius
                    bottomLeftRadius: footerSegment.bottomLeftRadius
                    bottomRightRadius: footerSegment.bottomRightRadius
                    color: Theming.withAlpha(Theming.surfaceTint, footerArea.containsPress ? Theming.opacityPress : footerArea.containsMouse ? Theming.opacityHover : 0)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "expand_more"
                        font.pixelSize: Theming.iconSizeSm
                        color: footerArea.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        fill: footerArea.containsMouse ? 1.0 : 0.0
                        rotation: root._expanded ? 180 : 0

                        Behavior on fill {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on rotation {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }

                    MatusText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root._expanded ? "Show less" : ("+ " + (root.notificationCount - 2) + " more")
                        color: footerArea.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }

                MatusRipple {
                    id: footerRipple

                    anchors.fill: parent
                    cornerRadius: footerSegment.bottomLeftRadius
                    rippleColor: Theming.surfaceTint
                }

                MouseArea {
                    id: footerArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => footerRipple.triggerRipple(mouse.x, mouse.y)
                    onClicked: root._expanded = !root._expanded
                }
            }
        }

        NumberAnimation {
            id: groupSnapBackAnim

            target: root
            property: "_groupSwipeX"
            to: 0
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        ParallelAnimation {
            id: groupExitAnim

            property bool leftExit: true

            onStopped: root.dismissGroupClicked(root.notifications)

            NumberAnimation {
                target: root
                property: "_groupSwipeX"
                to: groupExitAnim.leftExit ? -root.width * 1.5 : root.width * 1.5
                duration: MatusMotion.durationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }

            NumberAnimation {
                target: contentCard
                property: "opacity"
                to: 0
                duration: MatusMotion.durationMedium1
            }
        }
    }

    // Inner notification card delegate
    component NotificationItemDelegate: Item {
        id: itemRoot

        required property var notifData
        required property int itemIndex
        property bool isSingle: false
        property color contentColor: Theming.surfaceOn
        property real timeTick: 0

        readonly property real notifTime: notifData ? (notifData.timestamp ?? notifData.createdAt ?? 0) : 0
        readonly property bool isCritical: notifData ? !!(notifData.isCritical || notifData.urgency === 2) : false
        readonly property bool hasActions: !!(notifData && notifData.actions && notifData.actions.length > 0)
        readonly property bool hasSummary: !!(notifData && notifData.summary && notifData.summary.length > 0)
        readonly property bool hasBody: !!(notifData && notifData.body && notifData.body.length > 0)
        readonly property string imageSrc: {
            if (!notifData)
                return ""
            var raw = notifData.resolvedImage || notifData.cachedImagePath || notifData.image || ""
            if (raw.startsWith("/") && !raw.startsWith("file://"))
                return "file://" + raw
            return raw
        }
        readonly property bool hasPreviewImage: !!(notifData && notifData.image && notifData.image !== "" && notifData.image !== notifData.appIcon && imageSrc !== "")

        property real _itemSwipeX: 0
        readonly property real itemSwipeThreshold: width * 0.35
        readonly property bool isHidden: !root._expanded && itemIndex >= root.visibleCount
        readonly property real depart: itemSwipeThreshold > 0 ? Math.min(1, Math.abs(_itemSwipeX) / itemSwipeThreshold) : 0
        readonly property real presence: (1 - depart) * (innerCard.implicitHeight > 0 ? Math.min(1, height / innerCard.implicitHeight) : 0)
        readonly property real topEdgePresence: itemIndex > 0 ? root._itemPresence(itemIndex - 1) : 0
        readonly property real bottomEdgePresence: itemIndex + 1 < root.visibleCount ? root._itemPresence(itemIndex + 1) : root.notificationCount > 2 ? 1 : 0
        readonly property real topFree: Math.max(depart, 1 - topEdgePresence)
        readonly property real bottomFree: Math.max(depart, 1 - bottomEdgePresence)

        signal dismissClicked(var data)
        signal actionInvoked
        signal linkClicked

        function _startItemExit(left) {
            if (left === undefined)
                left = _itemSwipeX < 0
            itemExitAnim.leftExit = left
            itemExitAnim.start()
        }

        onNotifDataChanged: {
            _itemSwipeX = 0
            innerCard.opacity = 1.0
        }

        width: parent ? parent.width : 0
        implicitHeight: isHidden ? 0 : innerCard.implicitHeight
        height: implicitHeight
        visible: height > 0
        clip: isHidden || (root._animateHeight && height < innerCard.implicitHeight)
        opacity: isHidden ? 0 : 1.0

        Behavior on height {
            enabled: root._animateHeight

            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }

        DragHandler {
            id: itemSwipeHandler

            target: null
            xAxis.enabled: true
            yAxis.enabled: false
            onActiveChanged: {
                if (!active) {
                    if (Math.abs(itemRoot._itemSwipeX) > itemRoot.itemSwipeThreshold)
                        itemRoot._startItemExit(itemRoot._itemSwipeX < 0)
                    else
                        itemSnapBackAnim.start()
                }
            }
            onTranslationChanged: itemRoot._itemSwipeX = translation.x
        }

        NumberAnimation {
            id: itemSnapBackAnim

            target: itemRoot
            property: "_itemSwipeX"
            to: 0
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        ParallelAnimation {
            id: itemExitAnim

            property bool leftExit: true

            onStopped: itemRoot.dismissClicked(itemRoot.notifData)

            NumberAnimation {
                target: itemRoot
                property: "_itemSwipeX"
                to: itemExitAnim.leftExit ? -itemRoot.width * 1.5 : itemRoot.width * 1.5
                duration: MatusMotion.durationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }

            NumberAnimation {
                target: innerCard
                property: "opacity"
                to: 0
                duration: MatusMotion.durationMedium1
            }
        }

        // Inner card Connected-group segment
        NotificationConnectedCard {
            id: innerCard

            x: itemRoot._itemSwipeX
            width: itemRoot.width
            implicitHeight: itemColumn.implicitHeight + Theming.panelPaddingSm * 2
            height: implicitHeight
            customColor: Theming.withAlpha(innerHover.hovered ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
            topFree: itemRoot.topFree
            bottomFree: itemRoot.bottomFree
            animatedCorners: !itemSwipeHandler.active
            scale: itemSwipeHandler.active ? 1.0 : (innerHover.hovered ? 1.010 : 1.0)
            transformOrigin: Item.Center
            z: innerHover.hovered ? 2 : 1

            transform: Translate {
                y: itemSwipeHandler.active ? 0 : (innerHover.hovered ? Math.round(-1 * Theming.paddingMultiplier) : 0)

                Behavior on y {
                    enabled: !itemSwipeHandler.active

                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            Behavior on scale {
                enabled: !itemSwipeHandler.active

                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            HoverHandler {
                id: innerHover
            }

            ColumnLayout {
                id: itemColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPaddingSm
                spacing: Theming.spacingSm

                // Summary and relative timestamp row + item dismiss
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingSm
                    visible: itemRoot.hasSummary

                    MatusText {
                        Layout.fillWidth: true
                        text: itemRoot.notifData ? itemRoot.notifData.summary : ""
                        color: itemRoot.contentColor
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    MatusText {
                        visible: !itemRoot.isSingle && itemRoot.notifTime > 0
                        text: {
                            itemRoot.timeTick
                            return MatusNotificationService.relativeTime(itemRoot.notifTime)
                        }
                        color: Theming.withAlpha(itemRoot.contentColor, Theming.opacityHint)
                        size: Theming.fontSizeSmaller
                    }

                    // Item dismiss button (shown on multi-item groups)
                    NotificationGroupButton {
                        visible: !itemRoot.isSingle
                        Layout.alignment: Qt.AlignVCenter
                        buttonHeight: Math.round(24 * Theming.paddingMultiplier)
                        iconName: "close"
                        contentColor: itemRoot.contentColor
                        onClicked: itemRoot._startItemExit(false)
                    }
                }

                // Content row: Body text on the left, compact image circle on the right
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingSm
                    visible: itemRoot.hasBody || itemRoot.hasPreviewImage

                    MatusText {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        text: itemRoot.notifData ? itemRoot.notifData.body : ""
                        visible: itemRoot.hasBody
                        color: Theming.withAlpha(itemRoot.contentColor, Theming.opacitySecondary)
                        size: Theming.fontSizeSmall
                        wrapMode: Text.WordWrap
                        maximumLineCount: root._expanded ? 10 : 3
                        elide: Text.ElideRight
                        textFormat: (itemRoot.notifData && MarkdownDetect.isMarkdown(itemRoot.notifData.body)) ? Text.MarkdownText : Text.RichText
                        onLinkActivated: function (link) {
                            if (link.startsWith("http://") || link.startsWith("https://"))
                                Qt.openUrlExternally(link)
                            itemRoot.linkClicked()
                        }
                    }

                    // Compact image thumbnail circle
                    Rectangle {
                        visible: itemRoot.hasPreviewImage
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: Theming.iconCircleSize
                        implicitHeight: Theming.iconCircleSize
                        radius: Math.round(width / 2)
                        color: Theming.surfaceContainerHigh

                        MatusMaskedImage {
                            anchors.fill: parent
                            source: itemRoot.imageSrc
                            sourceSize: Qt.size(Theming.iconCircleSize * 2, Theming.iconCircleSize * 2)
                            radius: parent.radius
                            cache: false
                        }
                    }
                }

                // Action buttons
                NotificationActions {
                    Layout.fillWidth: true
                    visible: itemRoot.hasActions
                    notifData: itemRoot.notifData
                    onInvoked: itemRoot.actionInvoked()
                }
            }
        }
    }
}
