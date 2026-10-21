pragma ComponentBehavior: Bound

import "MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components

// Notification popup toast card supporting deck-stack peeking, smooth body & action expansion,
// rich markdown preview, inline actions, and swipe-to-dismiss.
Item {
    id: root

    // --- Public API ---
    required property var modelData
    required property int index
    readonly property var notifData: modelData || null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property color contentColor: root.isCritical ? Theming.errorContainerOn : Theming.surfaceOn
    readonly property int cardWidth: 380
    readonly property real swipeThreshold: cardWidth * 0.35
    readonly property bool hovered: hoverArea.containsMouse || chevronBtn.hovered

    // --- Expand & Body Sizing State ---
    property bool expanded: false
    property bool expanding: false
    readonly property bool hasBody: !!(root.notifData && root.notifData.body && root.notifData.body !== "")
    readonly property bool hasActions: !!(root.notifData && root.notifData.actions && root.notifData.actions.length > 0)
    readonly property real singleLineHeight: Math.ceil(singleLineMetrics.height)
    readonly property real collapsedBodyHeight: Math.min(singleLineHeight, bodyText.implicitHeight)
    readonly property bool hasExpandableContent: (root.hasBody && bodyText.implicitHeight > (root.collapsedBodyHeight + 2)) || root.hasActions

    // --- Stack Geometry & State ---
    readonly property real fanProgress: ListView.view ? ListView.view.fanProgress : 0.0
    readonly property int peek: ListView.view ? ListView.view.peek : Math.round(6 * Theming.paddingMultiplier)
    readonly property int fanGap: ListView.view ? ListView.view.fanGap : Theming.spacingXs
    // Side semantics from the host stack: atLeft mirrors entry/exit swipe travel,
    // growDown flips which card edge (top/bottom) is the anchored leading edge
    readonly property bool atLeft: ListView.view ? ListView.view.atLeft : false
    readonly property bool growDown: ListView.view ? ListView.view.growDown : false
    // Resting x of the visual card inside the window: left-anchored windows sit flush
    // with the screen edge, so the card rests at the window's content offset instead of
    // the swipe-travel buffer
    readonly property int restX: ListView.view ? ListView.view.contentX : root.leftSwipeBuffer
    readonly property bool isBottom: root.index === 0
    readonly property bool isTop: ListView.view ? (root.index >= ListView.view.count - 1) : true
    readonly property real depart: (root.dragActive || root.removing || root.snapping) && root.swipeThreshold > 0 ? Math.min(1, Math.abs(contentItem.x) / root.swipeThreshold) : 0
    readonly property real groupAmount: ListView.view && ListView.view.count > 1 ? Math.min(1, root.fanProgress) : 0
    // Corner freedom: index 0 leads the deck at the anchored edge (bottom edge in the
    // default upward stack, top edge when the stack grows downward)
    readonly property real leadingFree: Math.max(root.depart, root.isBottom ? 1.0 : (1.0 - root.groupAmount))
    readonly property real trailingFree: Math.max(root.depart, root.isTop ? 1.0 : (1.0 - root.groupAmount))
    readonly property real topFree: root.growDown ? root.leadingFree : root.trailingFree
    readonly property real bottomFree: root.growDown ? root.trailingFree : root.leadingFree
    readonly property bool dragActive: swipeHandler.active

    property bool removing: false
    property int lastDepth: 0
    readonly property int depth: (root.removing || root.dragActive) ? root.lastDepth : root.index
    readonly property bool front: root.depth === 0
    readonly property bool isInteractive: root.front || root.fanProgress > 0.3

    // --- Visual Config & Heights ---
    readonly property real targetCardHeight: Math.max(70, layout.implicitHeight + Theming.panelPaddingSm * 2)

    readonly property real collapsedSlotHeight: root.front ? root.targetCardHeight : root.peek
    readonly property real fannedSlotHeight: root.targetCardHeight + (root.front ? 0 : root.fanGap)
    readonly property real baseSlotHeight: root.collapsedSlotHeight + (root.fannedSlotHeight - root.collapsedSlotHeight) * root.fanProgress
    property string relativeTime: computeRelativeTime(root.notifData ? root.notifData.createdAt : 0)

    // --- Swipe Geometry ---
    readonly property int overshootBuffer: MatusConfig.animation.overshootEnabled ? MatusMotion.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, cardWidth)
    readonly property int rightSwipeBuffer: overshootBuffer

    // --- Drag & Exit State ---
    readonly property bool exiting: ListView.view ? ListView.view.isExiting(root.notifData) : false
    property real dragX: 0
    property bool snapping: false

    signal dismissRequested

    function computeRelativeTime(ts) {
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

    function startExit() {
        if (root.removing)
            return;
        root.removing = true;
        if (root.notifData)
            root.notifData.pauseTimer();
        exitAnim.start();
    }

    z: 100 - root.depth
    clip: false
    implicitWidth: cardWidth + leftSwipeBuffer + rightSwipeBuffer
    implicitHeight: root.baseSlotHeight

    onDepthChanged: {
        if (!root.removing)
            root.lastDepth = root.depth;
    }

    onExitingChanged: {
        if (root.exiting)
            root.startExit();
    }

    onExpandedChanged: {
        root.expanding = root.expanded;
        if (root.expanded && root.notifData) {
            root.notifData.pauseTimer();
        } else if (!root.expanded && !root.dragActive && (!ListView.view || !ListView.view.interacted) && root.notifData) {
            root.notifData.resumeTimer();
        }
    }

    Component.onCompleted: {
        root.lastDepth = root.depth;
        entryAnim.start();
    }

    TextMetrics {
        id: singleLineMetrics

        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        text: "Ag"
    }

    Timer {
        id: relativeTimeTimer

        interval: 30000
        repeat: true
        running: true
        onTriggered: root.relativeTime = root.computeRelativeTime(root.notifData ? root.notifData.createdAt : 0)
    }

    // New notification arrival slides in from the anchored horizontal screen edge
    MatusAnim {
        id: entryAnim

        target: contentItem
        property: "x"
        from: (root.atLeft ? -1 : 1) * (root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer)
        to: 0
        type: MatusAnim.DefaultSpatial
    }

    // Drag snap back uses effects curve (no overshoot)
    ParallelAnimation {
        id: snapBackAnim

        onStopped: {
            root.dragX = 0;
            root.snapping = false;
        }

        MatusAnim {
            target: contentItem
            property: "x"
            to: 0
            type: MatusAnim.DefaultEffects
        }

        MatusAnim {
            target: contentItem
            property: "opacity"
            to: 1
            type: MatusAnim.DefaultEffects
        }
    }

    // Exit is slide+fade only; the slot closes at model removal and the
    // ListView displaced transition animates the stack reflow (effects curve)
    ParallelAnimation {
        id: exitAnim

        // Exit toward the anchored screen edge (right stacks exit right, left stacks exit
        // left) so the card never crosses into the centered drawer
        MatusAnim {
            target: contentItem
            property: "x"
            to: (root.atLeft ? -1 : 1) * (root.cardWidth * 2 + root.leftSwipeBuffer + root.rightSwipeBuffer)
            type: MatusAnim.SlowEffects
        }

        MatusAnim {
            target: contentCard
            property: "opacity"
            to: 0
            type: MatusAnim.SlowEffects
        }
    }

    // Horizontal swipe gesture for dismissing individual cards
    DragHandler {
        id: swipeHandler

        enabled: root.isInteractive && !root.removing
        target: null
        xAxis.enabled: true
        yAxis.enabled: false

        onActiveChanged: {
            if (!active && !root.removing) {
                if (Math.abs(root.dragX) > root.swipeThreshold) {
                    root.dismissRequested();
                } else {
                    root.snapping = true;
                    snapBackAnim.start();
                }
            }
        }
        onTranslationChanged: {
            if (!root.removing && !root.snapping) {
                root.dragX = translation.x;
                contentItem.x = translation.x;
            }
        }
    }

    Binding {
        target: contentItem
        property: "opacity"
        value: 1 - Math.min(1, Math.abs(root.dragX) / root.cardWidth)
        when: !root.snapping && !root.removing
    }

    // Sliding content wrapper offset by swipe buffers for gesture and entry/exit travel.
    // Downward stacks anchor content to the slot top so peek overflow hides behind the
    // cards below; upward-growing (top-anchored) stacks anchor to the slot bottom so the
    // peek strip shows below the front card and the overflow hides behind it
    Item {
        id: contentItem

        y: root.growDown ? root.height - height : 0
        width: root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer
        height: contentCard.height

        NotificationConnectedCard {
            id: contentCard

            x: root.restX
            width: root.cardWidth
            height: root.targetCardHeight
            topFree: root.topFree
            bottomFree: root.bottomFree
            isCritical: root.isCritical
            color: Theming.surface // purposely not transparent
            opacity: 1.0 - root.depth * 0.15 * (1.0 - root.fanProgress)

            // Mouse interaction: body hover, right-click toggles expand, middle-click dismisses
            MouseArea {
                id: hoverArea

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.RightButton | Qt.MiddleButton
                z: 0

                onClicked: function (mouse) {
                    if (mouse.button === Qt.RightButton) {
                        if (root.hasExpandableContent)
                            root.expanded = !root.expanded;
                    } else if (mouse.button === Qt.MiddleButton) {
                        root.dismissRequested();
                    }
                }
            }

            // Card content: header and expandable content column
            Column {
                id: layout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPaddingSm
                spacing: Theming.spacingSm

                // Header row: icon, metadata/summary column, and expand chevron
                RowLayout {
                    id: headerRow

                    width: parent.width
                    spacing: Theming.spacingSm

                    NotificationIcon {
                        Layout.alignment: Qt.AlignTop
                        notifData: root.notifData
                        isCritical: root.isCritical
                        squircle: true
                    }

                    // Text column: App metadata and summary
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingXs

                        RowLayout {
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
                        }

                        // Summary title
                        MatusText {
                            Layout.fillWidth: true
                            text: root.notifData ? root.notifData.summary : ""
                            color: root.contentColor
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    // Expand / collapse chevron button
                    MatusIconButton {
                        id: chevronBtn

                        Layout.alignment: Qt.AlignTop
                        visible: root.hasExpandableContent && root.isInteractive
                        iconName: "expand_more"
                        iconColor: root.isCritical ? Theming.error : root.contentColor
                        bgColor: root.isCritical ? Theming.withAlpha(Theming.error, 0.18) : Theming.surfaceContainer
                        rotation: root.expanded ? 180 : 0
                        restShape: MaterialShape.Shape.Circle
                        morphShape: MaterialShape.Shape.Circle
                        onClicked: root.expanded = !root.expanded

                        Behavior on rotation {
                            MatusAnim {
                                type: MatusAnim.Standard
                            }
                        }
                    }
                }

                // Expandable content container: clips to 1 line of body when collapsed, unrolls body + actions on expand
                Item {
                    id: bodyContainer

                    x: Theming.iconCircleSize + Theming.spacing
                    width: parent.width - (Theming.iconCircleSize + Theming.spacing)
                    height: root.expanded ? expandedContent.implicitHeight : (root.hasBody ? root.collapsedBodyHeight : 0)
                    visible: root.hasBody || root.hasActions
                    clip: true

                    Behavior on height {
                        MatusAnim {
                            type: root.expanding ? MatusAnim.Emphasized : MatusAnim.Standard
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
                            maximumLineCount: 10
                            elide: Text.ElideRight
                            textFormat: (root.notifData && MarkdownDetect.isMarkdown(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                            onLinkActivated: function (link) {
                                if (link.startsWith("http://") || link.startsWith("https://"))
                                    Qt.openUrlExternally(link);
                            }
                        }

                        // Notification action buttons
                        NotificationActions {
                            id: notifActions

                            width: parent.width
                            visible: root.hasActions && root.isInteractive && root.expanded
                            notifData: root.notifData
                            enabled: root.isInteractive && root.expanded
                            onInvoked: root.dismissRequested()
                        }
                    }
                }
            }
        }
    }
}
