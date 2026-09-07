import "MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Modules.Bar.Popout.Notifications.Components

Item {
    id: root

    // --- Public API ---
    required property var modelData
    readonly property var notifData: modelData || null

    // Urgency-based so plain history snapshots (no NotifData helpers) style correctly
    readonly property bool isCritical: notifData ? notifData.urgency === NotificationUrgency.Critical : false
    readonly property color contentColor: root.isCritical ? Theming.errorContainerOn : Theming.surfaceOn
    // Bumped by the panel every 30s so relative timestamps re-render
    property real timeTick: 0
    property bool expanded: false
    property bool panelOpen: true
    readonly property real swipeThreshold: width * 0.3
    // History snapshots store `timestamp`, live NotifData carries `createdAt`
    readonly property real notifTime: root.notifData ? (root.notifData.timestamp ?? root.notifData.createdAt) : 0
    readonly property bool hasActions: notifData && notifData.actions && notifData.actions.length > 0

    // --- Expand & Swipe State ---
    property bool expanding: false
    property real swipeX: 0

    signal dismissClicked
    signal actionInvoked
    signal linkClicked

    // "now" / "5m ago" / "3h ago" / weekday-clock for older entries
    function formatTimeAgo(ts) {
        var diff = Date.now() - ts;
        if (diff < 60000)
            return "now";
        if (diff < 3600000)
            return Math.floor(diff / 60000) + "m ago";
        if (diff < 86400000)
            return Math.floor(diff / 3600000) + "h ago";
        return Qt.formatDateTime(new Date(ts), "ddd, hh:mm");
    }

    height: contentCard.height
    clip: true
    onExpandedChanged: expanding = expanded
    onPanelOpenChanged: if (!panelOpen)
        expanded = false

    // Card background — slides on swipe, fades on exit
    Rectangle {
        id: contentCard

        x: root.swipeX
        width: root.width
        height: layoutColumn.implicitHeight + Theming.panelPaddingSm
        radius: Theming.radiusMd
        color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)

        // Header + expandable detail stacked with zero spacing (seamless card stretch)
        Column {
            id: layoutColumn

            y: Theming.panelPaddingSm / 2
            width: parent.width
            spacing: 0

            // --- Header (fixed height, identical in both states) ---
            Item {
                width: parent.width
                height: Theming.rowHeight

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }

                // Header content: icon, title/subtitle, timestamp, expand chevron, dismiss
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.panelPaddingSm
                    anchors.rightMargin: Theming.panelPaddingSm
                    spacing: Theming.spacingMd

                    NotificationIcon {
                        Layout.alignment: Qt.AlignVCenter
                        notifData: root.notifData
                        isCritical: root.isCritical
                    }

                    // Summary + app name
                    Column {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            width: parent.width
                            text: root.notifData ? root.notifData.summary : ""
                            color: root.contentColor
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesDemiBold
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        Text {
                            width: parent.width
                            text: root.notifData ? (root.notifData.appName || "") : ""
                            color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    // Relative timestamp — re-evaluates on the panel's 30s tick
                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: {
                            root.timeTick;
                            return root.notifData ? root.formatTimeAgo(root.notifTime) : "";
                        }
                        color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                    }

                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "expand_more"
                        iconColor: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                        rotation: root.expanded ? 180 : 0
                        restShape: MaterialShape.Shape.Circle
                        morphShape: MaterialShape.Shape.Cookie7Sided
                        onClicked: root.expanded = !root.expanded

                        Behavior on rotation {
                            NumberAnimation {
                                duration: Theming.motionDurationFastEffects
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theming.motionCurveFastEffects
                            }
                        }
                    }
                }
            }

            // --- Expandable detail wrapper ---
            Item {
                width: parent.width
                height: root.expanded ? detailLayout.implicitHeight : 0
                visible: root.expanded || height > 0.5
                clip: true

                Behavior on height {
                    NumberAnimation {
                        duration: root.expanding ? Theming.motionDurationFastSpatial : Theming.plainDurationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root.expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
                    }
                }

                // Detail content: body text, action buttons, bottom spacer
                Column {
                    id: detailLayout

                    x: Theming.panelPaddingSm
                    width: parent.width - Theming.panelPaddingSm * 2

                    Text {
                        x: Theming.iconCircleSize + Theming.spacingMd
                        width: parent.width - x
                        topPadding: Theming.spacingSm
                        text: root.notifData ? root.notifData.body : ""
                        visible: text !== ""
                        color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        wrapMode: Text.WordWrap
                        maximumLineCount: 5
                        elide: Text.ElideRight
                        textFormat: (root.notifData && MarkdownDetect.isMarkdown(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                        onLinkActivated: function (link) {
                            if (link.startsWith("http://") || link.startsWith("https://"))
                                Qt.openUrlExternally(link);

                            root.linkClicked();
                        }
                    }

                    // spacing between body text and action buttons (only if both exist)
                    Item {
                        visible: root.hasActions
                        width: parent.width
                        height: Theming.spacing
                    }

                    RowLayout {
                        width: parent.width
                        spacing: Theming.spacing
                        visible: root.notifData && root.notifData.actions && root.notifData.actions.length > 0
                        height: visible ? implicitHeight : 0

                        NotificationActions {
                            id: notifActions

                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            notifData: root.notifData
                            onInvoked: root.actionInvoked()
                        }

                        MatusButton {
                            Layout.alignment: Qt.AlignVCenter
                            size: MatusButton.Size.XS
                            showText: false
                            iconName: "close"
                            customColor: notifActions.btnColor
                            customTextColor: notifActions.labelColor
                            onClicked: exitAnim.start()
                        }
                    }

                    // bottom spacer
                    Item {
                        width: parent.width
                        height: Theming.spacing
                    }
                }
            }
        }

        // --- Gesture Handling ---
        DragHandler {
            id: swipeHandler

            target: null
            xAxis.enabled: true
            yAxis.enabled: false
            onActiveChanged: {
                if (!active) {
                    if (Math.abs(root.swipeX) > root.swipeThreshold)
                        exitAnim.start();
                    else
                        snapBackAnim.start();
                }
            }
            onTranslationChanged: root.swipeX = translation.x
        }

        // --- Animations ---
        NumberAnimation {
            id: snapBackAnim

            target: root
            property: "swipeX"
            to: 0
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        ParallelAnimation {
            id: exitAnim

            onStopped: root.dismissClicked()

            NumberAnimation {
                target: root
                property: "swipeX"
                to: root.swipeX < 0 ? -root.width * 1.5 : root.width * 1.5
                duration: Theming.plainDurationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.plainEasingStandardAccel
            }

            NumberAnimation {
                target: contentCard
                property: "opacity"
                to: 0
                duration: Theming.plainDurationMedium1
            }
        }

        Binding {
            target: contentCard
            property: "opacity"
            when: swipeHandler.active
            value: 1 - Math.min(1, Math.abs(root.swipeX) / root.width)
        }
    }
}
