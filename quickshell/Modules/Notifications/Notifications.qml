pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar

// Screen-corner anchored notification popup stack with card deck peek and hover fan-out.
PanelWindow {
    id: root

    required property var bar
    // When true the toast deck never shows (e.g. island mode renders its own popups); window stays mapped, just hidden
    property bool suppressed: false
    readonly property int popupWidth: 380
    readonly property int maxVisible: MatusNotificationService.maxPopupCount
    readonly property int peek: Math.round(6 * Theming.paddingMultiplier)
    readonly property int fanGap: Theming.spacingXs

    // leftSwipeBuffer: drag/dismiss travel area (left half of the window, both sides)
    // rightSwipeBuffer: entry overshoot room past the resting position (screen-edge side)
    // verticalSwipeBuffer: same overshoot headroom along the anchored vertical edge
    readonly property int overshootBuffer: MatusConfig.animation.overshootEnabled ? MatusMotion.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, popupWidth)
    readonly property int rightSwipeBuffer: overshootBuffer
    readonly property int verticalSwipeBuffer: overshootBuffer

    // User-configurable screen corner: "top-left" | "top-right" | "bottom-left" | "bottom-right"
    readonly property string anchorPosition: MatusConfig.appearance.notifPosition
    readonly property bool atTop: root.anchorPosition.startsWith("top")
    readonly property bool atLeft: root.anchorPosition.endsWith("left")

    // Top-anchored stacks grow downward from the top edge (newest card at top)
    readonly property bool growDown: root.atTop

    // True when the bar shares the vertical edge the stack is anchored to
    readonly property bool barOnSameSide: bar && bar.geometry ? ((bar.geometry.isVertical) ? false : ((bar.geometry.orientation === BarGeometry.Orientation.Horizontal && bar.geometry.edge === BarGeometry.Edge.End) !== root.atTop)) : false
    readonly property bool barOnSideSide: bar && bar.geometry && bar.geometry.isVertical ? ((bar.geometry.edge === BarGeometry.Edge.Start && root.atLeft) || (bar.geometry.edge === BarGeometry.Edge.End && !root.atLeft)) : false

    // Base clearance from the anchored vertical edge: frame inset only; plus corner-radius rounding
    // (bar clearance is applied dynamically via barClearance so popups move with bar auto-hide)
    readonly property real baseVerticalMargin: Theming.barPadding + ((bar && bar.geometry.frameInset > 0 && !bar.state.fullscreen) ? bar.geometry.frameInset : 0) + (MatusConfig.appearance.screenCornerRadius > 0 ? Math.round(MatusConfig.appearance.screenCornerRadius / 2) : 0)

    // Dynamic bar clearance when the bar shares the same vertical edge, smoothly tracking bar revealProgress.
    // Reuses BarGeometry's exact start/end + far-edge clearance so island and bar share one far-edge formula.
    readonly property real barClearance: (bar && !bar.state.fullscreen && root.barOnSameSide) ? (((bar.geometry.orientation === BarGeometry.Orientation.Horizontal && bar.geometry.edge === BarGeometry.Edge.End) ? (bar.geometry.windowHeight - (bar.geometry.isDynamicIslandPill ? Math.min(bar.geometry.startPos, bar.geometry.windowHeight - bar.geometry.dynamicIslandFarEdge) : bar.geometry.startPos)) : (bar.geometry.isDynamicIslandPill ? Math.max(bar.geometry.endPos, bar.geometry.dynamicIslandFarEdge) : bar.geometry.endPos)) * (bar.state.revealProgress !== undefined ? bar.state.revealProgress : 1)) : 0
    readonly property real barSideClearance: (bar && !bar.state.fullscreen && root.barOnSideSide) ? (((bar.geometry.isVertical) ? (bar.geometry.edge === BarGeometry.Edge.Start ? bar.geometry.endPos : (bar.geometry.windowWidth - bar.geometry.startPos)) : 0) * (bar.state.revealProgress !== undefined ? bar.state.revealProgress : 1)) : 0

    // Clearance from the anchored horizontal edge; side bars add their far-edge distance.
    // Frame is already inside the side clearance, so do not add it again when
    // the bar shares the side (gap beyond the bar then matches the frame gap).
    readonly property real sideMargin: Theming.barPadding + ((bar && bar.geometry.frameInset > 0 && !bar.state.fullscreen && !root.barOnSideSide) ? bar.geometry.frameInset : 0) + (MatusConfig.appearance.screenCornerRadius > 0 ? Math.round(MatusConfig.appearance.screenCornerRadius / 2) : 0) + root.barSideClearance

    // Card resting x inside the window. Right-anchored windows keep the swipe travel area on
    // their left half with the right margin reduced by the overshoot buffer; left-anchored
    // windows sit flush with the screen edge instead, so the card rests at sideMargin and
    // swipe travel clips exactly at the screen edge
    readonly property int contentX: root.atLeft ? Math.round(root.sideMargin) : root.leftSwipeBuffer

    // Removal lands right after the slide-out finishes so the stack reflows
    // immediately instead of holding a dead gap
    readonly property int exitDuration: MatusMotion.durationSlowEffects + 100

    readonly property var allPopups: MatusNotificationService.popups || []

    property var _exitQueue: []

    property var _prevAll: []

    // Combined list of live and smoothly exiting popups, sorted newest-first
    readonly property var visiblePopups: {
        const out = []
        for (let i = 0; i < root.allPopups.length && out.length < root.maxVisible; i++)
            out.push(root.allPopups[i])
        for (let i = 0; i < root._exitQueue.length; i++) {
            const it = root._exitQueue[i].item
            if (out.indexOf(it) < 0)
                out.push(it)
        }
        out.sort(function (a, b) {
            const diff = (b.createdAt || 0) - (a.createdAt || 0)
            if (diff !== 0)
                return diff
            return (b.notifId || 0) - (a.notifId || 0)
        })
        return out
    }

    readonly property bool hasPopups: root.visiblePopups.length > 0 || root.allPopups.length > 0
    // Live region spanning the visible deck: top-anchored stacks grow downward from the
    // buffered top edge + bar clearance, bottom-anchored ones upward from the buffered bottom edge - bar clearance

    readonly property real stackTopY: root.atTop ? (root.verticalSwipeBuffer + Math.round(root.barClearance)) : Math.max(0, root.height - root.verticalSwipeBuffer - Math.round(root.barClearance) - popupListView.contentHeight)

    readonly property real stackBottomY: root.atTop ? (root.verticalSwipeBuffer + Math.round(root.barClearance) + popupListView.contentHeight) : (root.height - root.verticalSwipeBuffer - Math.round(root.barClearance))

    property real _settledStackTopY: root.stackTopY

    readonly property bool interacted: (hoverArea.containsMouse || popupListView.cardsHovered || popupListView.dragActive) && root.hasPopups

    readonly property bool expanded: root.interacted || fanHoldTimer.running

    property real _fanProgress: root.expanded ? 1.0 : 0.0

    property bool _lastInteractionWasDrag: false // to track interaction was swipe/drag
    property int relativeTimeTick: 0

    signal closeFinished

    function isExiting(item) {
        if (!item)
            return false
        return root._exitQueue.some(function (e) {
            return e.item === item
        })
    }

    WlrLayershell.namespace: "matushell:notifpopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    visible: root.hasPopups && !root.suppressed
    screen: bar ? bar.screen : null
    implicitWidth: popupWidth + leftSwipeBuffer + rightSwipeBuffer
    implicitHeight: screen ? Math.round(screen.height - root.baseVerticalMargin) : 800

    onHasPopupsChanged: {
        if (!root.hasPopups)
            root.closeFinished()
    }

    onAllPopupsChanged: {
        const all = root.allPopups
        const now = Date.now()
        const add = []
        for (let i = 0; i < root._prevAll.length; i++) {
            const it = root._prevAll[i]
            if (all.indexOf(it) < 0 && !root._exitQueue.some(function (e) {
                return e.item === it
            }))
                add.push({
                    "item": it,
                    "t": now
                })
        }
        if (add.length > 0)
            root._exitQueue = root._exitQueue.concat(add)
        root._prevAll = all.slice()
    }

    onInteractedChanged: {
        if (root.interacted) {
            root._lastInteractionWasDrag = false
            MatusNotificationService.setPopupsPaused(true)
        } else if (!root._lastInteractionWasDrag) {
            // Hover-only leave: no hold wait, countdown resumes right away
            MatusNotificationService.setPopupsPaused(false)
        }
        fanHoldTimer.restart()
    }

    // When dragged or swiped set the pause timer
    onExpandedChanged: {
        if (root.expanded)
            MatusNotificationService.setPopupsPaused(true)
    }

    on_FanProgressChanged: {
        if (!root.expanded && root._fanProgress <= 0)
            MatusNotificationService.setPopupsPaused(false)
    }

    onStackTopYChanged: {
        if (root.expanded || root._fanProgress > 0)
            root._settledStackTopY = root.stackTopY
        else
            maskSettleTimer.restart()
    }

    mask: Region {
        x: popupListView.dragActive ? 0 : root.contentX
        y: Math.round(root._settledStackTopY)
        width: popupListView.dragActive ? root.width : root.popupWidth
        height: Math.round(Math.max(0, root.stackBottomY - root._settledStackTopY))
    }

    anchors {
        top: root.atTop
        bottom: !root.atTop
        left: root.atLeft
        right: !root.atLeft
    }

    WlrLayershell.margins {
        top: root.atTop ? Math.round(root.baseVerticalMargin - root.verticalSwipeBuffer) : 0
        bottom: root.atTop ? 0 : Math.round(root.baseVerticalMargin - root.verticalSwipeBuffer)
        right: root.atLeft ? 0 : Math.round(root.sideMargin - root.rightSwipeBuffer)
    }

    // Shared 30s tick for popup relative timestamps (performance.md §12)
    Timer {
        interval: 30000
        repeat: true
        running: MatusNotificationService.popups.length > 0
        onTriggered: root.relativeTimeTick++
    }

    // Expiry timer for items transitioning through the exit queue
    Timer {
        interval: 50
        repeat: true
        running: root._exitQueue.length > 0
        onTriggered: {
            var now = Date.now()
            var keep = root._exitQueue.filter(function (e) {
                return now - e.t < root.exitDuration
            })
            if (keep.length !== root._exitQueue.length)
                root._exitQueue = keep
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
        onTriggered: root._settledStackTopY = root.stackTopY
    }

    // Animation driver for card deck expansion
    Behavior on _fanProgress {
        MatusAnim {
            type: MatusAnim.Emphasized
        }
    }

    Connections {
        function onPopupAdded(notifData) {
            // Pause during fan AND during collapse; the collapse landing frame resumes
            if ((root.expanded || root._fanProgress > 0) && notifData)
                notifData.pauseTimer()
        }

        target: MatusNotificationService
    }

    MouseArea {
        id: hoverArea

        x: root.contentX
        y: root.stackTopY
        width: root.popupWidth
        height: Math.round(root.stackBottomY - root.stackTopY)
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // Popup deck ListView growing from the anchored vertical edge (newest card at that edge)
    Item {
        id: listContainer

        anchors.fill: parent
        anchors.topMargin: root.atTop ? (root.verticalSwipeBuffer + Math.round(root.barClearance)) : 0
        anchors.bottomMargin: root.atTop ? 0 : (root.verticalSwipeBuffer + Math.round(root.barClearance))

        ListView {
            id: popupListView

            property real fanProgress: root._fanProgress
            property int peek: root.peek
            property int fanGap: root.fanGap
            property bool atLeft: root.atLeft
            property bool growDown: root.growDown
            property int contentX: root.contentX
            property int activeDrags: 0
            property int hoveredCards: 0
            readonly property bool dragActive: activeDrags > 0
            readonly property bool cardsHovered: hoveredCards > 0
            readonly property bool interacted: root.interacted

            function isExiting(item) {
                return root.isExiting(item)
            }

            onDragActiveChanged: {
                if (dragActive)
                    root._lastInteractionWasDrag = true
            }

            anchors.fill: parent
            orientation: Qt.Vertical
            verticalLayoutDirection: root.atTop ? ListView.TopToBottom : ListView.BottomToTop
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

                relativeTimeTick: root.relativeTimeTick

                onDismissRequested: {
                    if (notifData)
                        MatusNotificationService.dismissPopup(notifData)
                }

                onDragActiveChanged: {
                    if (dragActive !== wasDragging) {
                        wasDragging = dragActive
                        popupListView.activeDrags = Math.max(0, popupListView.activeDrags + (dragActive ? 1 : -1))
                        fanHoldTimer.restart()
                    }
                }

                onHoveredChanged: {
                    if (card.hovered !== wasHovered) {
                        wasHovered = card.hovered
                        popupListView.hoveredCards = Math.max(0, popupListView.hoveredCards + (card.hovered ? 1 : -1))
                    }
                }

                Component.onDestruction: {
                    if (wasDragging)
                        popupListView.activeDrags = Math.max(0, popupListView.activeDrags - 1)
                    if (wasHovered)
                        popupListView.hoveredCards = Math.max(0, popupListView.hoveredCards - 1)
                }
            }
        }
    }
}
