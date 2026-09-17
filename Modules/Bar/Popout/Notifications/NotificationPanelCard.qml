pragma ComponentBehavior: Bound

import "MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components

// Grouped notification card: hosts one or more notifications for a single app,
// supporting group-level clear/swipe and individual card actions/swipe.
Item {
    id: root

    // --- Public API ---
    required property var modelData
    readonly property var groupData: modelData || null
    readonly property var notifications: (groupData && groupData.notifications) ? groupData.notifications : []
    readonly property int notificationCount: notifications.length
    readonly property var latestNotif: notificationCount > 0 ? notifications[0] : null
    readonly property bool isCritical: groupData ? !!groupData.isCritical : false
    readonly property color contentColor: isCritical ? Theming.errorContainerOn : Theming.surfaceOn
    readonly property real latestTime: groupData ? (groupData.latestTime ?? 0) : 0

    // Bumped by the panel every 30s so relative timestamps re-render
    property real timeTick: 0
    property bool panelOpen: true
    property bool isHistory: false
    property bool expanded: false

    // --- Group Swipe State ---
    property real groupSwipeX: 0
    readonly property real groupSwipeThreshold: width * 0.35
    readonly property int visibleCount: expanded || notificationCount <= 2 ? notificationCount : 2

    signal dismissGroupClicked(var notifications)
    signal dismissNotificationClicked(var notifData)
    signal actionInvoked
    signal linkClicked

    // --- Functions ---
    function formatTimeAgo(ts) {
        if (!ts)
            return "now";
        var diff = Date.now() - ts;
        var mins = Math.floor(diff / 60000);
        if (mins < 1)
            return "now";
        if (mins < 60)
            return mins + "m ago";
        var hrs = Math.floor(mins / 60);
        if (hrs < 24)
            return hrs + "h ago";
        return Math.floor(hrs / 24) + "d ago";
    }

    function startGroupExit(left) {
        if (left === undefined)
            left = groupSwipeX < 0;
        groupExitAnim.leftExit = left;
        groupExitAnim.start();
    }

    // Presence of an inner card as an edge neighbor: 1 = firmly sharing an
    // edge, 0 = gone or still growing in after a removal reflow
    function itemPresence(idx) {
        var n = itemsColumn.children[idx];
        return n && n.presence !== undefined ? n.presence : 0;
    }

    width: parent ? parent.width : 0
    height: contentCard.height
    clip: true

    onPanelOpenChanged: {
        if (!panelOpen)
            expanded = false;
    }

    onGroupDataChanged: {
        groupSwipeX = 0;
        contentCard.opacity = 1.0;
    }

    // Group background card — slides on group swipe, fades on exit
    Rectangle {
        id: contentCard

        x: root.groupSwipeX
        width: root.width
        height: groupColumn.implicitHeight + Theming.panelPaddingSm * 2
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        Behavior on height {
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

            // --- Group Header  ---
            Item {
                id: groupHeader

                width: parent.width
                implicitHeight: headerLayout.implicitHeight

                DragHandler {
                    id: groupSwipeHandler

                    target: null
                    xAxis.enabled: true
                    yAxis.enabled: false
                    onActiveChanged: {
                        if (!active) {
                            if (Math.abs(root.groupSwipeX) > root.groupSwipeThreshold)
                                root.startGroupExit(root.groupSwipeX < 0);
                            else
                                groupSnapBackAnim.start();
                        }
                    }
                    onTranslationChanged: root.groupSwipeX = translation.x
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

                            Text {
                                text: root.groupData ? root.groupData.appName : ""
                                color: root.isCritical ? Theming.error : Theming.primary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: Theming.fontAxesDemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "\u00B7"
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                            }

                            Text {
                                text: {
                                    root.timeTick;
                                    return root.formatTimeAgo(root.latestTime);
                                }
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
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
                        rotated: root.expanded
                        onClicked: root.expanded = !root.expanded
                    }

                    // Clear group / dismiss button
                    NotificationGroupButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "close"
                        onClicked: root.startGroupExit(false)
                    }
                }
            }

            // --- Notifications List (Column of inner rectangles) ---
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
                    // ScriptModel diffs by notifId so removals emit granular row
                    // changes instead of resetting, letting the move transition run
                    model: ScriptModel {
                        objectProp: "notifId"
                        values: root.notifications
                    }

                    delegate: NotificationItemDelegate {
                        required property var modelData
                        required property int index

                        width: itemsColumn.width
                        notifData: modelData
                        itemIndex: index
                        isSingle: root.notificationCount === 1
                        isDimmed: !root.expanded && index === 1 && root.notificationCount > 2
                        contentColor: root.contentColor
                        timeTick: root.timeTick
                        onDismissClicked: function (data) {
                            root.dismissNotificationClicked(data);
                        }
                        onActionInvoked: root.actionInvoked()
                        onLinkClicked: root.linkClicked()
                    }
                }
            }

            // --- Expand / Collapse Footer Segment (when 3+ notifications exist), last connected segment ---
            Rectangle {
                id: footerSegment

                // Top corners stay connected to the last visible card, morphing
                // free as it slides away; the footer is always the bottom end
                readonly property real topFree: root.visibleCount > 0 ? 1 - root.itemPresence(root.visibleCount - 1) : 1

                width: parent.width
                implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                visible: root.notificationCount > 2
                topLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * topFree
                topRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * topFree
                bottomLeftRadius: Theming.radiusLg
                bottomRightRadius: Theming.radiusLg
                color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.appearance.layerTransparency + 0.15) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency + 0.35)

                Behavior on topLeftRadius {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on topRightRadius {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                // Hover/press state layer, corners track the connected segment
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: footerSegment.topLeftRadius
                    topRightRadius: footerSegment.topRightRadius
                    bottomLeftRadius: footerSegment.bottomLeftRadius
                    bottomRightRadius: footerSegment.bottomRightRadius
                    color: Theming.withAlpha(root.contentColor, footerArea.containsPress ? Theming.opacityPress : footerArea.containsMouse ? Theming.opacityHover : 0)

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
                        color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                        rotation: root.expanded ? 180 : 0

                        Behavior on rotation {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.expanded ? "Show less" : ("+ " + (root.notificationCount - 2) + " more")
                        color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        font.variableAxes: Theming.fontAxesMedium
                    }
                }

                MouseArea {
                    id: footerArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }
            }
        }

        // --- Animations ---
        NumberAnimation {
            id: groupSnapBackAnim

            target: root
            property: "groupSwipeX"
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
                property: "groupSwipeX"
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

    // --- Inline Delegate for Child Notifications ---
    component NotificationItemDelegate: Item {
        id: itemRoot

        // --- Public API ---
        required property var notifData
        required property int itemIndex
        property bool isSingle: false
        property bool isDimmed: false
        property color contentColor: Theming.surfaceOn
        property real timeTick: 0

        readonly property real notifTime: notifData ? (notifData.timestamp ?? notifData.createdAt ?? 0) : 0
        readonly property bool isCritical: notifData ? !!(notifData.isCritical || notifData.urgency === 2) : false
        readonly property bool hasActions: !!(notifData && notifData.actions && notifData.actions.length > 0)
        readonly property bool hasSummary: !!(notifData && notifData.summary && notifData.summary.length > 0)
        readonly property bool hasBody: !!(notifData && notifData.body && notifData.body.length > 0)
        readonly property string imageSrc: {
            if (!notifData)
                return "";
            var raw = notifData.resolvedImage || notifData.cachedImagePath || notifData.image || "";
            if (raw.startsWith("/") && !raw.startsWith("file://"))
                return "file://" + raw;
            return raw;
        }
        readonly property bool hasPreviewImage: !!(notifData && notifData.image && notifData.image !== "" && notifData.image !== notifData.appIcon && imageSrc !== "")

        // --- Local State ---
        property real itemSwipeX: 0
        readonly property real itemSwipeThreshold: width * 0.35
        readonly property bool isHidden: !root.expanded && itemIndex >= root.visibleCount
        // Dynamic connected rounding (same scheme as the toast deck): shared
        // edges hold radiusTrack corners, free or departing edges morph toward
        // radiusLg. Presence folds in the neighbor's height fraction so a card
        // growing in after a removal re-attaches its edges smoothly
        readonly property real depart: itemSwipeThreshold > 0 ? Math.min(1, Math.abs(itemSwipeX) / itemSwipeThreshold) : 0
        readonly property real presence: (1 - depart) * (innerCard.implicitHeight > 0 ? Math.min(1, height / innerCard.implicitHeight) : 0)
        readonly property real topEdgePresence: itemIndex > 0 ? root.itemPresence(itemIndex - 1) : 0
        readonly property real bottomEdgePresence: itemIndex + 1 < root.visibleCount ? root.itemPresence(itemIndex + 1) : root.notificationCount > 2 ? 1 : 0
        readonly property real topFree: Math.max(depart, 1 - topEdgePresence)
        readonly property real bottomFree: Math.max(depart, 1 - bottomEdgePresence)

        signal dismissClicked(var data)
        signal actionInvoked
        signal linkClicked

        // --- Functions ---
        function startItemExit(left) {
            if (left === undefined)
                left = itemSwipeX < 0;
            itemExitAnim.leftExit = left;
            itemExitAnim.start();
        }

        onNotifDataChanged: {
            itemSwipeX = 0;
            innerCard.opacity = 1.0;
        }

        width: parent ? parent.width : 0
        height: isHidden ? 0 : innerCard.implicitHeight
        visible: height > 0
        clip: true
        opacity: isHidden ? 0 : isDimmed ? 0.65 : 1.0

        Behavior on height {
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
                    if (Math.abs(itemRoot.itemSwipeX) > itemRoot.itemSwipeThreshold)
                        itemRoot.startItemExit(itemRoot.itemSwipeX < 0);
                    else
                        itemSnapBackAnim.start();
                }
            }
            onTranslationChanged: itemRoot.itemSwipeX = translation.x
        }

        NumberAnimation {
            id: itemSnapBackAnim

            target: itemRoot
            property: "itemSwipeX"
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
                property: "itemSwipeX"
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
        Rectangle {
            id: innerCard

            x: itemRoot.itemSwipeX
            width: itemRoot.width
            implicitHeight: itemColumn.implicitHeight + Theming.panelPaddingSm * 2
            topLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * itemRoot.topFree
            topRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * itemRoot.topFree
            bottomLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * itemRoot.bottomFree
            bottomRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * itemRoot.bottomFree
            color: itemRoot.isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.appearance.layerTransparency + 0.15) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency + 0.35)

            Behavior on topLeftRadius {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on topRightRadius {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on bottomLeftRadius {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on bottomRightRadius {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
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

                    Text {
                        Layout.fillWidth: true
                        text: itemRoot.notifData ? itemRoot.notifData.summary : ""
                        color: itemRoot.contentColor
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesDemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        visible: !itemRoot.isSingle && itemRoot.notifTime > 0
                        text: {
                            itemRoot.timeTick;
                            return root.formatTimeAgo(itemRoot.notifTime);
                        }
                        color: Theming.withAlpha(itemRoot.contentColor, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                    }

                    // Item dismiss button (shown on multi-item groups)
                    NotificationGroupButton {
                        visible: !itemRoot.isSingle
                        Layout.alignment: Qt.AlignVCenter
                        buttonHeight: Math.round(24 * Theming.paddingMultiplier)
                        iconName: "close"
                        contentColor: itemRoot.contentColor
                        onClicked: itemRoot.startItemExit(false)
                    }
                }

                // Content row: Body text on the left, compact image circle on the right
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingSm
                    visible: itemRoot.hasBody || itemRoot.hasPreviewImage

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        text: itemRoot.notifData ? itemRoot.notifData.body : ""
                        visible: itemRoot.hasBody
                        color: Theming.withAlpha(itemRoot.contentColor, Theming.opacitySecondary)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        wrapMode: Text.WordWrap
                        maximumLineCount: root.expanded ? 10 : 3
                        elide: Text.ElideRight
                        textFormat: (itemRoot.notifData && MarkdownDetect.isMarkdown(itemRoot.notifData.body)) ? Text.MarkdownText : Text.RichText
                        onLinkActivated: function (link) {
                            if (link.startsWith("http://") || link.startsWith("https://"))
                                Qt.openUrlExternally(link);
                            itemRoot.linkClicked();
                        }
                    }

                    // Compact image thumbnail circle
                    Rectangle {
                        visible: itemRoot.hasPreviewImage
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: Theming.iconCircleSize
                        implicitHeight: Theming.iconCircleSize
                        radius: Math.round(width / 2)
                        color: Theming.surfaceContainerHighest

                        MatusMaskedImage {
                            anchors.fill: parent
                            source: itemRoot.imageSrc
                            sourceSize: Qt.size(Theming.iconCircleSize * 2, Theming.iconCircleSize * 2)
                            radius: parent.radius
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
