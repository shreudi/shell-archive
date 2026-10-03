pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components.Animations

// Bottom-right anchored notification popup stack container with card deck peek and hover fan-out
PanelWindow {
    id: root

    // --- Public API ---
    required property var bar
    readonly property int popupWidth: 380
    readonly property int maxVisible: MatusNotificationService.maxPopupCount
    readonly property int peek: Math.round(6 * Theming.paddingMultiplier)
    readonly property int fanGap: Theming.spacingXs

    // --- Swipe & Headroom Geometry ---
    readonly property int overshootBuffer: MatusConfig.animation.overshootEnabled ? MatusMotion.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, popupWidth)
    readonly property int rightSwipeBuffer: overshootBuffer
    readonly property int bottomSwipeBuffer: overshootBuffer

    // --- Positioning & Clearance ---
    // Anchored at bottom-right corner, clearing frame insets, bar padding, and screen corner radius
    readonly property real baseBottomMargin: Theming.barPadding + ((bar && !bar.fullscreen) ? (bar.isBottom ? (bar.contentHeight + bar.bottomPad + (bar.mergedWithFrame ? 0 : bar.frameInset)) : (bar.frameInset > 0 ? bar.frameInset : 0)) : 0) + (MatusConfig.appearance.screenCornerRadius > 0 ? Math.round(MatusConfig.appearance.screenCornerRadius / 2) : 0)
    readonly property real baseRightMargin: Theming.barPadding + ((bar && bar.frameInset > 0 && !bar.fullscreen) ? bar.frameInset : 0) + (MatusConfig.appearance.screenCornerRadius > 0 ? Math.round(MatusConfig.appearance.screenCornerRadius / 2) : 0)

    // --- Live & Exit Queue Management ---
    // Removal lands right after the slide-out finishes so the stack reflows
    // immediately instead of holding a dead gap
    readonly property int exitDuration: MatusMotion.durationSlowEffects + 100
    readonly property var allPopups: MatusNotificationService.popups || []
    property var exitQueue: []
    property var prevAll: []

    // Combined list of live and smoothly exiting popups, sorted newest-first
    readonly property var visiblePopups: {
        const out = [];
        for (let i = 0; i < root.allPopups.length && out.length < root.maxVisible; i++)
            out.push(root.allPopups[i]);
        for (let i = 0; i < root.exitQueue.length; i++) {
            const it = root.exitQueue[i].item;
            if (out.indexOf(it) < 0)
                out.push(it);
        }
        out.sort(function (a, b) {
            const diff = (b.createdAt || 0) - (a.createdAt || 0);
            if (diff !== 0)
                return diff;
            return (b.notifId || 0) - (a.notifId || 0);
        });
        return out;
    }

    readonly property bool hasPopups: root.visiblePopups.length > 0 || root.allPopups.length > 0
    readonly property real stackTopY: Math.max(0, root.height - root.bottomSwipeBuffer - popupListView.contentHeight)
    property real settledStackTopY: root.stackTopY

    // --- Fan & Hover State ---
    readonly property bool interacted: (hoverArea.containsMouse || popupListView.cardsHovered || popupListView.dragActive) && root.hasPopups
    readonly property bool expanded: root.interacted || fanHoldTimer.running
    property real fanProgress: root.expanded ? 1.0 : 0.0
    property bool lastInteractionWasDrag: false // to track interaction was swipe/drag

    function isExiting(item) {
        if (!item)
            return false;
        return root.exitQueue.some(function (e) {
            return e.item === item;
        });
    }

    WlrLayershell.namespace: "matushell:notifpopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    visible: root.hasPopups
    screen: bar ? bar.screen : null
    implicitWidth: popupWidth + leftSwipeBuffer + rightSwipeBuffer
    implicitHeight: screen ? Math.round(screen.height - root.baseBottomMargin) : 800

    onAllPopupsChanged: {
        const all = root.allPopups;
        const now = Date.now();
        const add = [];
        for (let i = 0; i < root.prevAll.length; i++) {
            const it = root.prevAll[i];
            if (all.indexOf(it) < 0 && !root.exitQueue.some(function (e) {
                return e.item === it;
            }))
                add.push({
                    "item": it,
                    "t": now
                });
        }
        if (add.length > 0)
            root.exitQueue = root.exitQueue.concat(add);
        root.prevAll = all.slice();
    }

    onInteractedChanged: {
        if (root.interacted) {
            root.lastInteractionWasDrag = false;
            MatusNotificationService.setPopupsPaused(true);
        } else if (!root.lastInteractionWasDrag) {
            // Hover-only leave: no hold wait, countdown resumes right away
            MatusNotificationService.setPopupsPaused(false);
        }
        fanHoldTimer.restart();
    }

    // When dragged or swiped set the pause timer
    onExpandedChanged: {
        if (root.expanded)
            MatusNotificationService.setPopupsPaused(true);
    }

    onFanProgressChanged: {
        if (!root.expanded && root.fanProgress <= 0)
            MatusNotificationService.setPopupsPaused(false);
    }

    onStackTopYChanged: {
        if (root.expanded || root.fanProgress > 0)
            root.settledStackTopY = root.stackTopY;
        else
            maskSettleTimer.restart();
    }

    mask: Region {
        x: popupListView.dragActive ? 0 : root.leftSwipeBuffer
        y: Math.round(root.settledStackTopY)
        width: popupListView.dragActive ? root.width : root.popupWidth
        height: Math.round(Math.max(0, root.height - root.bottomSwipeBuffer - root.settledStackTopY))
    }

    anchors {
        bottom: true
        right: true
    }

    WlrLayershell.margins {
        bottom: Math.round(root.baseBottomMargin - root.bottomSwipeBuffer)
        right: Math.round(root.baseRightMargin - root.rightSwipeBuffer)
    }

    // Expiry timer for items transitioning through the exit queue
    Timer {
        interval: 50
        repeat: true
        running: root.exitQueue.length > 0
        onTriggered: {
            var now = Date.now();
            var keep = root.exitQueue.filter(function (e) {
                return now - e.t < root.exitDuration;
            });
            if (keep.length !== root.exitQueue.length)
                root.exitQueue = keep;
        }
    }

    // Minimum fanned hold after the last hover/drag interaction
    Timer {
        id: fanHoldTimer

        interval: 1000
    }

    // Debounces input-mask updates until stack geometry stops changing
    Timer {
        id: maskSettleTimer

        interval: 150
        onTriggered: root.settledStackTopY = root.stackTopY
    }

    // Animation driver for card deck expansion
    Behavior on fanProgress {
        MatusAnim {
            type: MatusAnim.Emphasized
        }
    }

    Connections {
        function onPopupAdded(notifData) {
            // Pause during fan AND during collapse; the collapse landing frame resumes
            if ((root.expanded || root.fanProgress > 0) && notifData)
                notifData.pauseTimer();
        }

        target: MatusNotificationService
    }

    MouseArea {
        id: hoverArea

        x: root.leftSwipeBuffer
        y: root.stackTopY
        width: root.popupWidth
        height: Math.round(root.height - root.stackTopY)
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // Bottom-to-top popup deck ListView container anchored to bottom
    Item {
        id: listContainer

        anchors.fill: parent
        anchors.bottomMargin: root.bottomSwipeBuffer

        ListView {
            id: popupListView

            property real fanProgress: root.fanProgress
            property int peek: root.peek
            property int fanGap: root.fanGap
            property int activeDrags: 0
            property int hoveredCards: 0
            readonly property bool dragActive: activeDrags > 0
            readonly property bool cardsHovered: hoveredCards > 0
            readonly property bool interacted: root.interacted

            function isExiting(item) {
                return root.isExiting(item);
            }

            onDragActiveChanged: {
                if (dragActive)
                    root.lastInteractionWasDrag = true;
            }

            anchors.fill: parent
            orientation: Qt.Vertical
            verticalLayoutDirection: ListView.BottomToTop
            spacing: 0
            clip: false
            interactive: false
            currentIndex: -1

            // Remaining notifications glide when a card enters/leaves the model (exit-queue
            // removal, new arrival) instead of jumping to their re-indexed slot.
            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: MatusMotion.durationSlowEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveSlowEffects
                }
            }

            model: ScriptModel {
                objectProp: "notifId"
                values: root.visiblePopups
            }

            delegate: NotificationPopupCard {
                id: card

                property bool wasHovered: false
                property bool wasDragging: false

                onDismissRequested: {
                    if (notifData)
                        MatusNotificationService.dismissPopup(notifData);
                }

                onDragActiveChanged: {
                    if (dragActive !== wasDragging) {
                        wasDragging = dragActive;
                        popupListView.activeDrags = Math.max(0, popupListView.activeDrags + (dragActive ? 1 : -1));
                        fanHoldTimer.restart();
                    }
                }

                onHoveredChanged: {
                    if (card.hovered !== wasHovered) {
                        wasHovered = card.hovered;
                        popupListView.hoveredCards = Math.max(0, popupListView.hoveredCards + (card.hovered ? 1 : -1));
                    }
                }

                Component.onDestruction: {
                    if (wasDragging)
                        popupListView.activeDrags = Math.max(0, popupListView.activeDrags - 1);
                    if (wasHovered)
                        popupListView.hoveredCards = Math.max(0, popupListView.hoveredCards - 1);
                }
            }
        }
    }
}
