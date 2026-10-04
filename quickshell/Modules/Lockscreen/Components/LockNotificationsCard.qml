pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components as NotifComponents

// Translucent glass notification deck for the lockscreen: displays 3 cards
// in a stacked deck with peeking cards, smoothly fanning out on hover into up to 8
// connected glass cards with a more-notifications bubble below.
Item {
    id: root

    // --- Public API ---
    readonly property var activeItems: MatusNotificationService.notifications.length > 0 ? MatusNotificationService.notifications : MatusNotificationService.historyList
    readonly property int totalCount: root.activeItems.length
    readonly property int maxStacked: 3
    readonly property int maxFanned: 8
    readonly property var displayItems: root.activeItems.slice(0, root.maxFanned)
    readonly property bool hasNotifications: root.totalCount > 0

    // --- Stack & Fan Geometry ---
    readonly property real peek: Math.round(14 * Theming.paddingMultiplier)
    readonly property real fanGap: 0
    readonly property bool hovered: hoverArea.containsMouse
    property real fanProgress: root.hovered ? 1.0 : 0.0

    // Card height calculation
    readonly property real defaultCardHeight: Math.round(68 * Theming.paddingMultiplier)
    readonly property int visibleStackedCount: Math.min(root.displayItems.length, root.maxStacked)
    readonly property int visibleFannedCount: root.displayItems.length
    readonly property real collapsedDeckHeight: root.visibleStackedCount > 0 ? (root.defaultCardHeight + (root.visibleStackedCount - 1) * root.peek) : 0
    readonly property real fannedDeckHeight: root.visibleFannedCount > 0 ? (root.visibleFannedCount * root.defaultCardHeight + (root.visibleFannedCount - 1) * root.fanGap) : 0
    readonly property real currentDeckHeight: root.collapsedDeckHeight + (root.fannedDeckHeight - root.collapsedDeckHeight) * root.fanProgress

    // Remaining overflow count
    readonly property int remainingCount: root.fanProgress > 0.5 ? (root.totalCount - root.visibleFannedCount) : (root.totalCount - root.visibleStackedCount)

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

    function cardY(index) {
        var collapsedY = Math.min(index, root.maxStacked - 1) * root.peek;
        var fannedY = index * (root.defaultCardHeight + root.fanGap);
        return collapsedY + (fannedY - collapsedY) * root.fanProgress;
    }

    // --- Layout & Geometry ---
    implicitWidth: Math.round(360 * Theming.paddingMultiplier)
    implicitHeight: mainLayout.implicitHeight
    width: implicitWidth
    height: implicitHeight
    visible: root.hasNotifications

    Behavior on fanProgress {
        MatusAnim {
            type: MatusAnim.Emphasized
        }
    }

    MouseArea {
        id: hoverArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    ColumnLayout {
        id: mainLayout

        anchors.fill: parent
        spacing: Math.round(12 * Theming.spacingMultiplier)

        // Stacked / Fanned deck viewport
        Item {
            id: deckContainer

            Layout.fillWidth: true
            implicitHeight: root.currentDeckHeight
            height: implicitHeight
            clip: false

            Repeater {
                model: root.displayItems

                delegate: Item {
                    id: cardItem

                    required property var modelData
                    required property int index

                    readonly property bool isCritical: !!(modelData && (modelData.isCritical || modelData.urgency === 2))
                    readonly property color contentColor: cardItem.isCritical ? Theming.errorContainerOn : Theming.surfaceOn

                    // Connected rectangle edge freedom: all 1.0 (even radii) when stacked, connected when fanned
                    readonly property real topFree: cardItem.index === 0 ? 1.0 : (1.0 - root.fanProgress)
                    readonly property real bottomFree: cardItem.index === root.displayItems.length - 1 ? 1.0 : (1.0 - root.fanProgress)

                    readonly property bool isBeyondStack: cardItem.index >= root.maxStacked

                    width: deckContainer.width
                    height: root.defaultCardHeight
                    y: root.cardY(cardItem.index)
                    z: 100 - cardItem.index

                    scale: cardItem.isBeyondStack ? (1.0 - (2 * 0.035) * (1.0 - root.fanProgress)) : (1.0 - (cardItem.index * 0.035) * (1.0 - root.fanProgress))
                    opacity: cardItem.isBeyondStack ? root.fanProgress : (1.0 - (cardItem.index * 0.12) * (1.0 - root.fanProgress))
                    visible: opacity > 0
                    transformOrigin: Item.Top

                    // Connected glass card background
                    NotifComponents.NotificationConnectedCard {
                        anchors.fill: parent
                        customColor: Theming.withAlpha(Theming.surfaceContainer, 0.55)
                        topFree: cardItem.topFree
                        bottomFree: cardItem.bottomFree
                        isCritical: cardItem.isCritical
                        border.width: 1
                        border.color: Theming.withAlpha(Theming.outlineVariant, 0.25)
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                        spacing: Math.round(3 * Theming.spacingMultiplier)

                        // Header row: App icon + App Name + Timestamp
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            NotifComponents.NotificationIcon {
                                Layout.preferredWidth: Math.round(22 * Theming.paddingMultiplier)
                                Layout.preferredHeight: Math.round(22 * Theming.paddingMultiplier)
                                Layout.alignment: Qt.AlignVCenter
                                notifData: cardItem.modelData
                                squircle: true
                            }

                            MatusText {
                                text: (cardItem.modelData.displayAppName || cardItem.modelData.appName || "Notification").toUpperCase()
                                color: cardItem.isCritical ? Theming.error : Theming.withAlpha(cardItem.contentColor, Theming.opacitySecondary)
                                size: Theming.fontSizeSmallest
                                weight: MatusText.Weight.DemiBold
                                elide: Text.ElideRight
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusText {
                                text: root.formatTimeAgo(cardItem.modelData.createdAt || cardItem.modelData.timestamp)
                                color: Theming.withAlpha(cardItem.contentColor, Theming.opacityHint)
                                size: Theming.fontSizeSmallest
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        // Summary / Title
                        MatusText {
                            visible: (cardItem.modelData.summary || "") !== ""
                            text: cardItem.modelData.summary || ""
                            color: cardItem.contentColor
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            Layout.fillWidth: true
                        }

                        // Body preview
                        MatusText {
                            visible: (cardItem.modelData.body || "") !== ""
                            text: cardItem.modelData.body || ""
                            color: Theming.withAlpha(cardItem.contentColor, Theming.opacitySecondary)
                            size: Theming.fontSizeSmallie
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }

        // "+ N more notifications" bubble pill below the card deck
        Rectangle {
            visible: root.remainingCount > 0
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: pillText.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
            implicitHeight: Math.round(28 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.6)
            border.width: 1
            border.color: Theming.withAlpha(Theming.outlineVariant, 0.25)

            MatusText {
                id: pillText

                anchors.centerIn: parent
                text: "+" + root.remainingCount + " more notifications"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                size: Theming.fontSizeSmallie
                weight: MatusText.Weight.Medium
            }
        }
    }
}
