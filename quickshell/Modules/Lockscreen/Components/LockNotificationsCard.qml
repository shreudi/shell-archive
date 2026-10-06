pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components as NotifComponents

// Translucent frosted glass notification deck for the lockscreen: displays 3 cards
// in a stacked deck with peeking cards and MultiEffect depth blur, smoothly fanning out
// on hover into up to 8 connected glass cards accommodating multi-line notification bodies.
Item {
    id: root

    // --- Public API ---
    // DND suppresses the live notification list, but persisted history stays visible on the lock screen.
    readonly property var activeItems: MatusNotificationService.dndEnabled || MatusNotificationService.notifications.length === 0 ? MatusNotificationService.historyList : MatusNotificationService.notifications
    readonly property int totalCount: root.activeItems.length
    readonly property int maxStacked: 3
    readonly property int maxFanned: 8
    readonly property var displayItems: root.activeItems.slice(0, root.maxFanned)
    readonly property bool hasNotifications: root.totalCount > 0

    // --- Stack & Fan Geometry ---
    readonly property int cardWidth: Math.round(380 * Theming.paddingMultiplier)
    readonly property real peek: Math.round(14 * Theming.paddingMultiplier)
    readonly property real fanGap: 0

    // Card heights are measured from laid-out delegates instead, the store is unbound
    readonly property real minCardHeight: Math.round(74 * Theming.paddingMultiplier)
    property var cardHeights: []

    // Deck heights
    readonly property int visibleStackedCount: Math.min(root.displayItems.length, root.maxStacked)
    readonly property real topCardHeight: root.displayItems.length > 0 ? root.cardHeightAt(0) : root.minCardHeight
    readonly property real collapsedDeckHeight: root.visibleStackedCount > 0 ? (root.topCardHeight + (root.visibleStackedCount - 1) * root.peek) : 0
    readonly property real fannedDeckHeight: root.computeFannedDeckHeight()
    readonly property real currentDeckHeight: root.collapsedDeckHeight + (root.fannedDeckHeight - root.collapsedDeckHeight) * root.fanProgress

    // Hover & Fan State
    readonly property bool hovered: hoverArea.containsMouse
    readonly property bool expanded: root.hovered || fanHoldTimer.running
    property real fanProgress: root.expanded ? 1.0 : 0.0

    // Remaining overflow count
    readonly property int remainingCount: root.fanProgress > 0.5 ? (root.totalCount - root.displayItems.length) : (root.totalCount - root.visibleStackedCount)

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

    function noteCardHeight(index, h) {
        if (index < 0 || index >= root.cardHeights.length || root.cardHeights[index] === h)
            return;
        var next = root.cardHeights.slice();
        next[index] = h;
        root.cardHeights = next;
    }

    function cardHeightAt(index) {
        return root.cardHeights[index] || root.minCardHeight;
    }

    function fannedY(targetIndex) {
        var y = 0;
        for (var i = 0; i < targetIndex && i < root.displayItems.length; i++) {
            y += root.cardHeightAt(i) + root.fanGap;
        }
        return y;
    }

    function computeFannedDeckHeight() {
        var h = 0;
        for (var i = 0; i < root.displayItems.length; i++) {
            h += root.cardHeightAt(i);
            if (i > 0)
                h += root.fanGap;
        }
        return h;
    }

    function cardY(index) {
        var collapsedY = Math.min(index, root.maxStacked - 1) * root.peek;
        var targetFannedY = root.fannedY(index);
        return collapsedY + (targetFannedY - collapsedY) * root.fanProgress;
    }

    function resetCardHeights() {
        var next = [];
        for (var i = 0; i < root.displayItems.length; i++)
            next.push(root.minCardHeight);
        root.cardHeights = next;
    }

    onDisplayItemsChanged: root.resetCardHeights()

    // --- Layout & Geometry ---
    implicitWidth: root.cardWidth
    implicitHeight: mainLayout.implicitHeight
    width: implicitWidth
    height: implicitHeight
    visible: root.hasNotifications

    Behavior on fanProgress {
        MatusAnim {
            type: MatusAnim.Emphasized
        }
    }

    // Debounce hold timer to prevent jitter on edge exits
    Timer {
        id: fanHoldTimer

        interval: 350
    }

    MouseArea {
        id: hoverArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onContainsMouseChanged: {
            if (containsMouse)
                fanHoldTimer.stop();
            else
                fanHoldTimer.restart();
        }
    }

    ColumnLayout {
        id: mainLayout

        anchors.fill: parent
        spacing: Math.round(10 * Theming.spacingMultiplier)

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
                    readonly property real cardMargin: Math.round(12 * Theming.paddingMultiplier)
                    readonly property real targetHeight: Math.max(root.minCardHeight, cardContent.implicitHeight + 2 * cardItem.cardMargin)
                    readonly property real currentHeight: root.topCardHeight + (cardItem.targetHeight - root.topCardHeight) * root.fanProgress
                    readonly property bool isBeyondStack: cardItem.index >= root.maxStacked

                    // Connected rectangle edge freedom: all 1.0 (even radii) when stacked, connected when fanned
                    readonly property real groupAmount: root.displayItems.length > 1 ? Math.min(1, root.fanProgress) : 0
                    readonly property real topFree: cardItem.index === 0 ? 1.0 : (1.0 - cardItem.groupAmount)
                    readonly property real bottomFree: cardItem.index === root.displayItems.length - 1 ? 1.0 : (1.0 - cardItem.groupAmount)

                    width: deckContainer.width
                    height: cardItem.currentHeight
                    y: root.cardY(cardItem.index)
                    z: 100 - cardItem.index

                    scale: cardItem.isBeyondStack ? (1.0 - (2 * 0.035) * (1.0 - root.fanProgress)) : (1.0 - (cardItem.index * 0.035) * (1.0 - root.fanProgress))
                    opacity: cardItem.isBeyondStack ? root.fanProgress : 1.0
                    transformOrigin: Item.Top

                    Component.onCompleted: root.noteCardHeight(cardItem.index, cardItem.targetHeight)
                    onTargetHeightChanged: root.noteCardHeight(cardItem.index, cardItem.targetHeight)

                    // Frosted connected glass card background with MultiEffect blurred shadow (decoupled from text)
                    Rectangle {
                        id: cardBg

                        readonly property real baseAlpha: (MatusConfig.configLoaded ? MatusConfig.lockscreen.elementTransparency : 88) / 100

                        anchors.fill: parent
                        color: cardItem.isCritical ? Theming.withAlpha(Theming.errorContainer, 0.90) : Theming.withAlpha(Theming.surfaceContainerHigh, cardBg.baseAlpha)
                        border.width: 1
                        border.color: cardItem.isCritical ? Theming.withAlpha(Theming.error, 0.5) : Theming.withAlpha(Theming.outlineVariant, 0.35)

                        topLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * cardItem.topFree
                        topRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * cardItem.topFree
                        bottomLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * cardItem.bottomFree
                        bottomRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * cardItem.bottomFree

                        layer.enabled: MatusConfig.appearance.shadowsEnabled
                        layer.smooth: true
                        layer.effect: MultiEffect {
                            shadowEnabled: MatusConfig.appearance.shadowsEnabled
                            blurMax: 20
                            shadowBlur: 0.75
                            shadowColor: Theming.shadow
                            shadowOpacity: 0.4
                            shadowVerticalOffset: 2
                        }
                    }

                    // Card content
                    RowLayout {
                        id: cardContent

                        anchors.fill: parent
                        anchors.margins: cardItem.cardMargin
                        spacing: Math.round(10 * Theming.spacingMultiplier)
                        opacity: cardItem.index === 0 ? 1.0 : root.fanProgress
                        clip: true

                        // Left App Icon
                        NotifComponents.NotificationIcon {
                            Layout.preferredWidth: Math.round(36 * Theming.paddingMultiplier)
                            Layout.preferredHeight: Math.round(36 * Theming.paddingMultiplier)
                            Layout.alignment: Qt.AlignTop
                            notifData: cardItem.modelData
                            squircle: true
                        }

                        // Right text column
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            spacing: Math.round(2 * Theming.spacingMultiplier)

                            // Header row: App Name + Timestamp
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theming.spacingSm

                                MatusText {
                                    text: (cardItem.modelData.displayAppName || cardItem.modelData.appName || "Notification").toUpperCase()
                                    color: cardItem.isCritical ? Theming.error : Theming.withAlpha(cardItem.contentColor, Theming.opacitySecondary)
                                    size: Theming.fontSizeSmallest
                                    weight: MatusText.Weight.DemiBold
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                MatusText {
                                    text: root.formatTimeAgo(cardItem.modelData.createdAt || cardItem.modelData.timestamp)
                                    color: Theming.withAlpha(cardItem.contentColor, Theming.opacityHint)
                                    size: Theming.fontSizeSmallest
                                    Layout.alignment: Qt.AlignRight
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

                            // Body preview (multi-line wrap)
                            MatusText {
                                visible: (cardItem.modelData.body || "") !== ""
                                text: cardItem.modelData.body || ""
                                color: Theming.withAlpha(cardItem.contentColor, Theming.opacitySecondary)
                                size: Theming.fontSizeSmallie
                                wrapMode: Text.WordWrap
                                elide: Text.ElideRight
                                maximumLineCount: 3
                                lineHeight: 1.15
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // "+ N more notifications" bubble pill below the card deck
        Rectangle {
            id: overflowPill

            visible: root.remainingCount > 0
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: pillLayout.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
            implicitHeight: Math.round(28 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainerHigh, (MatusConfig.configLoaded ? MatusConfig.lockscreen.elementTransparency : 88) / 100)
            border.width: 1
            border.color: Theming.withAlpha(Theming.outlineVariant, 0.4)

            layer.enabled: MatusConfig.appearance.shadowsEnabled
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: MatusConfig.appearance.shadowsEnabled
                blurMax: 16
                shadowBlur: 0.6
                shadowColor: Theming.shadow
                shadowOpacity: 0.35
                shadowVerticalOffset: 1
            }

            RowLayout {
                id: pillLayout

                anchors.centerIn: parent
                spacing: Theming.spacingXs

                MatusIcon {
                    text: "notifications"
                    font.pixelSize: Theming.fontSizeSmallest
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    text: "+" + root.remainingCount + " more notifications"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    size: Theming.fontSizeSmallie
                    weight: MatusText.Weight.Medium
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }
}
