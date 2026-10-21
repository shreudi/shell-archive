pragma ComponentBehavior: Bound

import "../../Popout/Notifications/MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components as NotifComponents

// Dynamic Island Notification Popup expanded card:
// Displays incoming notification toasts inside the island background with rich markdown,
// action chips, MatusProgressIndicator timeout bar, hover pause/expand, and swipe/click dismissal.
Item {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    readonly property var notifData: (MatusNotificationService.popups && MatusNotificationService.popups.length > 0) ? MatusNotificationService.popups[MatusNotificationService.popups.length - 1] : null
    readonly property int popupCount: MatusNotificationService.popups ? MatusNotificationService.popups.length : 0
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color contentColor: root.isCritical ? Theming.errorContainerOn : Theming.surfaceOn

    property bool manualExpanded: false
    readonly property bool isHovered: hoverTracker.hovered
    readonly property bool isFullyExpanded: root.manualExpanded || root.isHovered
    readonly property bool hasBody: !!(root.notifData && root.notifData.body && root.notifData.body !== "")
    readonly property bool hasActions: !!(root.notifData && root.notifData.actions && root.notifData.actions.length > 0)
    readonly property bool hasExpandableContent: root.hasBody || root.hasActions

    readonly property real cardWidth: Math.round(360 * Theming.paddingMultiplier)
    readonly property real swipeThreshold: cardWidth * 0.35
    readonly property real singleLineHeight: Math.ceil(singleLineMetrics.height)
    readonly property real collapsedBodyHeight: Math.min(singleLineHeight, bodyText.implicitHeight)

    property string relativeTime: computeRelativeTime(root.notifData ? root.notifData.createdAt : 0)

    // --- Functions ---
    function computeRelativeTime(ts) {
        if (!ts)
            return "now";
        const diff = Date.now() - ts;
        const mins = Math.floor(diff / 60000);
        if (mins < 1)
            return "now";
        if (mins < 60)
            return mins + "m ago";
        const hrs = Math.floor(mins / 60);
        if (hrs < 24)
            return hrs + "h ago";
        return Math.floor(hrs / 24) + "d ago";
    }

    function dismiss() {
        if (!root.notifData)
            return;
        MatusNotificationService.dismissPopup(root.notifData);
    }

    // --- Layout & Geometry ---
    implicitWidth: cardWidth
    implicitHeight: layout.implicitHeight + (progressBar.visible ? progressBar.height + Theming.spacingSm : 0)
    width: implicitWidth
    height: implicitHeight

    TextMetrics {
        id: singleLineMetrics

        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        text: "Ag"
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.active && root.notifData !== null
        onTriggered: root.relativeTime = root.computeRelativeTime(root.notifData ? root.notifData.createdAt : 0)
    }

    HoverHandler {
        id: hoverTracker

        onHoveredChanged: {
            if (root.notifData) {
                if (hoverTracker.hovered)
                    root.notifData.pauseTimer();
                else
                    root.notifData.resumeTimer();
            }
        }
    }

    // Swipe-to-dismiss gesture
    DragHandler {
        id: swipeHandler

        target: null
        xAxis.enabled: true
        yAxis.enabled: false

        onActiveChanged: {
            if (!active) {
                if (Math.abs(contentArea.x) > root.swipeThreshold) {
                    root.dismiss();
                    contentArea.x = 0;
                } else {
                    snapBackAnim.start();
                }
            }
        }
        onTranslationChanged: {
            contentArea.x = translation.x;
        }
    }

    ParallelAnimation {
        id: snapBackAnim

        MatusAnim {
            target: contentArea
            property: "x"
            to: 0
            type: MatusAnim.DefaultEffects
        }

        MatusAnim {
            target: contentArea
            property: "opacity"
            to: 1
            type: MatusAnim.DefaultEffects
        }
    }

    Binding {
        target: contentArea
        property: "opacity"
        value: 1 - Math.min(1, Math.abs(contentArea.x) / root.cardWidth)
        when: swipeHandler.active
    }

    Item {
        id: contentArea

        anchors.fill: parent

        // Card right-click / middle-click
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton | Qt.MiddleButton
            z: 0

            onClicked: function (mouse) {
                if (mouse.button === Qt.MiddleButton) {
                    root.dismiss();
                } else if (mouse.button === Qt.RightButton) {
                    if (root.hasExpandableContent)
                        root.manualExpanded = !root.manualExpanded;
                }
            }
        }

        Column {
            id: layout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Theming.spacingSm

            // Header row matching NotificationPopupCard
            RowLayout {
                width: parent.width
                spacing: Theming.spacing

                NotifComponents.NotificationIcon {
                    Layout.alignment: Qt.AlignTop
                    notifData: root.notifData
                    isCritical: root.isCritical
                    squircle: true
                }

                // Text column: App metadata and summary
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacing

                        MatusText {
                            text: root.notifData ? root.notifData.displayAppName : ""
                            color: root.isCritical ? Theming.error : Theming.primary
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            elide: Text.ElideRight
                        }

                        MatusText {
                            text: "\u00B7"
                            color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                            size: Theming.fontSizeSmallie
                        }

                        MatusText {
                            text: root.relativeTime
                            color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                            size: Theming.fontSizeSmall
                        }

                        // Queued popups counter badge
                        Rectangle {
                            visible: root.popupCount > 1
                            height: Math.round(16 * Theming.paddingMultiplier)
                            width: queueBadgeText.implicitWidth + Math.round(8 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: Theming.surfaceContainerHigh
                            Layout.alignment: Qt.AlignVCenter

                            MatusText {
                                id: queueBadgeText

                                anchors.centerIn: parent
                                text: "+" + (root.popupCount - 1)
                                color: Theming.primary
                                size: Theming.fontSizeSmallest
                                weight: MatusText.Weight.Medium
                            }
                        }
                    }

                    // Summary title
                    MatusText {
                        Layout.fillWidth: true
                        text: root.notifData ? root.notifData.summary : ""
                        color: root.contentColor
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: root.isFullyExpanded ? 3 : 1
                    }
                }

                // Expand / Collapse Chevron Button
                MatusIconButton {
                    Layout.alignment: Qt.AlignTop
                    visible: root.hasExpandableContent
                    iconName: "expand_more"
                    iconColor: root.isCritical ? Theming.error : root.contentColor
                    bgColor: root.isCritical ? Theming.withAlpha(Theming.error, 0.18) : Theming.withAlpha(Theming.surfaceVariant, 0.5)
                    rotation: root.isFullyExpanded ? 180 : 0
                    onClicked: root.manualExpanded = !root.manualExpanded

                    Behavior on rotation {
                        MatusAnim {
                            type: MatusAnim.Standard
                        }
                    }
                }

                // Dismiss Button
                MatusIconButton {
                    Layout.alignment: Qt.AlignTop
                    iconName: "close"
                    iconColor: root.isCritical ? Theming.error : root.contentColor
                    bgColor: root.isCritical ? Theming.withAlpha(Theming.error, 0.18) : Theming.withAlpha(Theming.surfaceVariant, 0.5)
                    onClicked: root.dismiss()
                }
            }

            // Expandable content container: indented like NotificationPopupCard
            Item {
                id: bodyContainer

                x: Theming.iconCircleSize + Theming.spacing
                width: parent.width - (Theming.iconCircleSize + Theming.spacing)
                height: root.isFullyExpanded ? expandedContent.implicitHeight : (root.hasBody ? root.collapsedBodyHeight : 0)
                visible: root.hasBody || root.hasActions
                clip: true

                Behavior on height {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Column {
                    id: expandedContent

                    width: parent.width
                    spacing: Theming.spacingSm

                    MatusText {
                        id: bodyText

                        width: parent.width
                        visible: root.hasBody
                        text: root.notifData ? root.notifData.body : ""
                        color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                        size: Theming.fontSizeSmall
                        wrapMode: Text.WordWrap
                        maximumLineCount: root.isFullyExpanded ? 10 : 1
                        elide: Text.ElideRight
                        textFormat: (root.notifData && MarkdownDetect.isMarkdown(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                        onLinkActivated: function (link) {
                            if (link.startsWith("http://") || link.startsWith("https://"))
                                Qt.openUrlExternally(link);
                        }
                    }

                    // Notification action buttons (revealed when expanded on hover or chevron)
                    NotifComponents.NotificationActions {
                        id: notifActions

                        width: parent.width
                        visible: root.hasActions && root.isFullyExpanded
                        notifData: root.notifData
                        enabled: root.isFullyExpanded
                        onInvoked: root.dismiss()
                    }
                }
            }

            // Material Design 3 determinate progress indicator tracking timeout
            MatusProgressIndicator {
                id: progressBar

                width: parent.width
                visible: root.notifData && root.notifData.effectiveTimeout > 0
                progress: root.notifData ? root.notifData.timeoutProgress : 1.0
                progressColor: root.isCritical ? Theming.error : Theming.primary
                trackColor: Theming.withAlpha(root.isCritical ? Theming.error : Theming.primary, 0.2)
                thickness: Math.round(3 * Theming.paddingMultiplier)
                showStopIndicator: false
                animate: true
            }
        }
    }
}
