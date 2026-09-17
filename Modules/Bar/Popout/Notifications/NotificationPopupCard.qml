pragma ComponentBehavior: Bound

import "MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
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
    // Dynamic connected rounding (Android-style): each edge's corners morph
    // between radiusTrack (sharing an edge with a neighbor) and radiusLg
    // (free edge) based on how far cards have actually slid. Departure is
    // measured from contentItem.x so entry, drag, snap-back and exit all
    // track continuously instead of flipping at model reflow
    readonly property real depart: Math.min(1, Math.abs(contentItem.x) / root.swipeThreshold)
    // Group participation: only while the deck is fanned out with 2+ cards
    readonly property real groupAmount: ListView.view && ListView.view.count > 1 ? Math.min(1, root.fanProgress) : 0
    // Edge presence: 1 = neighbor card shares this edge (BottomToTop: above
    // is index+1, below is index-1), 0 = deck end or departing neighbor
    readonly property real topEdgePresence: ListView.view && root.index < ListView.view.count - 1 ? 1 - root.neighborDepart(root.index + 1) : 0
    readonly property real bottomEdgePresence: ListView.view && root.index > 0 ? 1 - root.neighborDepart(root.index - 1) : 0
    // Corner freedom: how far this edge's corners morph toward radiusLg
    readonly property real topFree: Math.max(root.depart, 1 - root.groupAmount * root.topEdgePresence)
    readonly property real bottomFree: Math.max(root.depart, 1 - root.groupAmount * root.bottomEdgePresence)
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

    function neighborDepart(idx) {
        var n = ListView.view ? ListView.view.itemAtIndex(idx) : null;
        return n ? n.depart : 1;
    }

    z: 100 - root.depth
    clip: false
    implicitWidth: cardWidth + leftSwipeBuffer + rightSwipeBuffer
    // Slot height animates only via fanProgress; removal reflow belongs to the
    // ListView displaced transition, so it must never be animated here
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

    // New notification arrival uses spatial overshoot curve
    MatusAnim {
        id: entryAnim

        target: contentItem
        property: "x"
        from: root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer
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

        // Purposely always move to the right so doesnt look weird and overlap with drawer
        MatusAnim {
            target: contentItem
            property: "x"
            to: root.cardWidth * 2 + root.leftSwipeBuffer + root.rightSwipeBuffer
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

    // Sliding content wrapper offset by swipe buffers for gesture and entry/exit travel
    Item {
        id: contentItem

        width: root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer
        height: contentCard.height

        Rectangle {
            id: contentCard

            x: root.leftSwipeBuffer
            width: root.cardWidth
            height: root.targetCardHeight
            color: Theming.surfaceContainer
            opacity: 1.0 - root.depth * 0.15 * (1.0 - root.fanProgress)
            topLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.topFree
            topRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.topFree
            bottomLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.bottomFree
            bottomRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.bottomFree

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
                    spacing: Theming.spacing

                    NotificationIcon {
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

                            Text {
                                text: root.notifData ? root.notifData.displayAppName : ""
                                color: root.isCritical ? Theming.error : Theming.primary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                                font.variableAxes: Theming.fontAxesDemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "\u00B7"
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                            }

                            Text {
                                text: root.relativeTime
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                            }
                        }

                        // Summary title
                        Text {
                            Layout.fillWidth: true
                            text: root.notifData ? root.notifData.summary : ""
                            color: root.contentColor
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesDemiBold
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
                        customBgColor: root.isCritical ? Theming.withAlpha(Theming.error, 0.18) : Theming.surfaceContainerHigh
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

                        Text {
                            id: bodyText

                            width: parent.width
                            visible: root.hasBody
                            text: root.notifData ? root.notifData.body : ""
                            color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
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
                        }
                    }
                }
            }
        }
    }
}
