pragma ComponentBehavior: Bound

import "../../Popout/Notifications/MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components
import qs.Modules.Bar.Popout.Notifications.Components as NotifComponents

// Dynamic Island Notification Popup
Item {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    readonly property var notifData: (MatusNotificationService.popups && MatusNotificationService.popups.length > 0) ? MatusNotificationService.popups[MatusNotificationService.popups.length - 1] : null
    readonly property int popupCount: MatusNotificationService.popups ? MatusNotificationService.popups.length : 0
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color contentColor: root.isCritical ? Theming.errorContainerOn : Theming.surfaceOn
    readonly property bool isHovered: hoverTracker.hovered
    readonly property bool hasBody: !!(root.notifData && root.notifData.body && root.notifData.body !== "")
    readonly property bool hasActions: !!(root.notifData && root.notifData.actions && root.notifData.actions.length > 0)

    readonly property real cardWidth: Math.round(380 * Theming.paddingMultiplier)
    readonly property real swipeThreshold: cardWidth * 0.35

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
    implicitHeight: layout.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Timer {
        interval: 30000
        repeat: true
        running: root.active && root.notifData !== null
        onTriggered: root.relativeTime = root.computeRelativeTime(root.notifData ? root.notifData.createdAt : 0)
    }

    // Hover handler: pauses auto-dismiss countdown while cursor is over the card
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

        // Card click handler for default action or dismiss
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            z: 0

            onClicked: function (mouse) {
                if (mouse.button === Qt.MiddleButton) {
                    root.dismiss();
                } else if (mouse.button === Qt.LeftButton) {
                    if (root.notifData) {
                        const actions = root.notifData.actions ?? [];
                        const def = actions.find(a => a.identifier === "default");
                        if (def)
                            def.invoke();
                        root.dismiss();
                    }
                }
            }
        }

        ColumnLayout {
            id: layout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Theming.spacingSm

            // Main Notification Row: Avatar on the left, Android metadata/text on the right
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacing

                // App/Sender Icon (squircle avatar, 32px)
                NotifComponents.NotificationIcon {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: Theming.iconCircleSize
                    Layout.preferredHeight: Theming.iconCircleSize
                    notifData: root.notifData
                    isCritical: root.isCritical
                    squircle: true
                }

                // Android-style text block
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingXs

                    // Header row: App Name · Time, queue badge, and close button
                    RowLayout {
                        id: headerLine

                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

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
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Bold
                        }

                        MatusText {
                            text: root.relativeTime
                            color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                            size: Theming.fontSizeSmall
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // Queued notifications badge (+N)
                        Rectangle {
                            visible: root.popupCount > 1
                            implicitWidth: Math.round(18 * Theming.paddingMultiplier)
                            implicitHeight: Math.round(18 * Theming.paddingMultiplier)
                            radius: implicitHeight / 2
                            color: Theming.surfaceContainerHigh
                            Layout.alignment: Qt.AlignVCenter

                            MatusText {
                                id: queueBadgeText

                                anchors.centerIn: parent
                                text: "+" + (root.popupCount - 1)
                                color: Theming.primary
                                size: Theming.fontSizeSmallest
                            }
                        }

                        // Close button
                        MouseArea {
                            id: closeBtn

                            Layout.preferredWidth: Math.round(18 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(18 * Theming.paddingMultiplier)
                            Layout.alignment: Qt.AlignVCenter
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            z: 2
                            onClicked: root.dismiss()

                            Rectangle {
                                anchors.fill: parent
                                radius: height / 2
                                color: closeBtn.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent"

                                Behavior on color {
                                    MatusBarColorAnimation {}
                                }

                                MatusIcon {
                                    anchors.centerIn: parent
                                    font.pixelSize: Theming.iconSizeSm
                                    text: "close"
                                    color: closeBtn.containsMouse ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

                                    Behavior on color {
                                        MatusBarColorAnimation {}
                                    }
                                }
                            }
                        }
                    }

                    // Title / Sender Summary
                    MatusText {
                        id: titleText

                        Layout.fillWidth: true
                        text: root.notifData ? root.notifData.summary : ""
                        color: root.contentColor
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    // Message Body (elided if long, never overlaps progress indicator)
                    MatusText {
                        id: bodyText

                        Layout.fillWidth: true
                        visible: root.hasBody
                        text: root.notifData ? root.notifData.body : ""
                        color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                        size: Theming.fontSizeSmall
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        textFormat: (root.notifData && MarkdownDetect.isMarkdown(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                        onLinkActivated: function (link) {
                            if (link.startsWith("http://") || link.startsWith("https://"))
                                Qt.openUrlExternally(link);
                        }
                    }

                    // Action buttons (smoothly fades in on hover in sync with background)
                    Item {
                        id: actionsWrapper

                        Layout.fillWidth: true
                        Layout.topMargin: (root.hasActions && root.isHovered) ? Math.round(6 * Theming.paddingMultiplier) : 0
                        implicitHeight: (root.hasActions && root.isHovered) ? notifActions.implicitHeight : 0
                        visible: root.hasActions
                        opacity: (root.hasActions && root.isHovered) ? 1.0 : 0.0

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        NotifComponents.NotificationActions {
                            id: notifActions

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            notifData: root.notifData
                            enabled: root.isHovered
                            z: 2
                            onInvoked: root.dismiss()
                        }
                    }
                }
            }

            // MatusProgressIndicator tracking auto-timeout countdown
            MatusProgressIndicator {
                id: progressBar

                Layout.fillWidth: true
                Layout.topMargin: Math.round(8 * Theming.paddingMultiplier)
                Layout.bottomMargin: Math.round(2 * Theming.paddingMultiplier)
                visible: root.notifData && root.notifData.effectiveTimeout > 0
                progress: root.notifData ? root.notifData.timeoutProgress : 1.0
                progressColor: root.isCritical ? Theming.error : Theming.primary
                trackColor: Theming.withAlpha(root.isCritical ? Theming.error : Theming.primary, 0.2)
                thickness: Math.round(3 * Theming.paddingMultiplier)
                showStopIndicator: false
            }
        }
    }
}
