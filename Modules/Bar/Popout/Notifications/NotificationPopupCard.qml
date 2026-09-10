import "MarkdownDetect.js" as MarkdownDetect
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Bar.Popout.Notifications.Components

// Squircle-styled popup toast card supporting deck-stack peeking, hover expansion, smart icon symbols, and swipe-to-dismiss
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

    // --- Stack Geometry & State ---
    readonly property real fanProgress: ListView.view ? ListView.view.fanProgress : 0.0
    readonly property int peek: ListView.view ? ListView.view.peek : 12
    readonly property int fanGap: ListView.view ? ListView.view.fanGap : 8
    readonly property bool dragActive: swipeHandler.active

    property bool removing: false
    property int lastDepth: 0
    readonly property int depth: (root.removing || root.dragActive) ? root.lastDepth : root.index
    readonly property bool front: root.depth === 0
    readonly property bool isInteractive: root.front || root.fanProgress > 0.3
    readonly property bool shouldCollapseSlotOnExit: !root.front || root.fanProgress > 0.3

    property real collapseFactor: 1.0

    // --- Visual Config ---
    readonly property bool showProgressBar: root.notifData && root.notifData.effectiveTimeout > 0 && root.notifData.remainingTime > 0
    readonly property bool hasTimeout: root.notifData && root.notifData.effectiveTimeout > 0
    readonly property real targetCardHeight: Math.max(70, layout.implicitHeight + Theming.panelPadding * 2 + (root.hasTimeout ? Theming.spacingLg : 0))

    readonly property real collapsedSlotHeight: root.front ? root.targetCardHeight : root.peek
    readonly property real fannedSlotHeight: root.targetCardHeight + (root.front ? 0 : root.fanGap)
    readonly property real baseSlotHeight: root.collapsedSlotHeight + (root.fannedSlotHeight - root.collapsedSlotHeight) * root.fanProgress
    property string relativeTime: computeRelativeTime(root.notifData ? root.notifData.createdAt : 0)

    // --- Swipe Geometry ---
    readonly property int overshootBuffer: MatusConfig.animation.overshootEnabled ? MatusMotion.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, cardWidth)
    readonly property int rightSwipeBuffer: overshootBuffer

    // --- State ---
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

    implicitHeight: root.baseSlotHeight * root.collapseFactor

    onDepthChanged: {
        if (!root.removing)
            root.lastDepth = root.depth;
    }

    onExitingChanged: {
        if (root.exiting)
            root.startExit();
    }

    Component.onCompleted: {
        root.lastDepth = root.depth;
        entryAnim.start();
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

    // Exit and slot repositioning uses effects curves (no overshoot)
    ParallelAnimation {
        id: exitAnim

        MatusAnim {
            target: contentItem
            property: "x"
            to: root.cardWidth * 2 + root.leftSwipeBuffer + root.rightSwipeBuffer
            type: MatusAnim.DefaultEffects
        }

        MatusAnim {
            target: contentCard
            property: "opacity"
            to: 0
            type: MatusAnim.DefaultEffects
        }

        SequentialAnimation {
            PauseAnimation {
                duration: MatusMotion.durationFastEffects
            }

            MatusAnim {
                target: root
                property: "collapseFactor"
                to: root.shouldCollapseSlotOnExit ? 0.0 : 1.0
                type: MatusAnim.DefaultEffects
            }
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
        value: 1 - Math.min(1, Math.max(0, -root.dragX) / root.cardWidth)
        when: !root.snapping && !root.removing
    }

    // Sliding content wrapper offset by swipe buffers for gesture and entry/exit travel
    Item {
        id: contentItem

        width: root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer
        height: contentCard.height

        // Card background rectangle with elevation and opacity
        Rectangle {
            id: contentCard

            x: root.leftSwipeBuffer
            width: root.cardWidth
            height: root.targetCardHeight
            radius: Theming.radiusLg
            color: Theming.surfaceContainer
            border.width: root.isCritical ? 1 : 0
            border.color: root.isCritical ? Theming.error : "transparent"
            opacity: 1.0 - 0.15 * root.depth * (1.0 - root.fanProgress)
            layer.enabled: swipeHandler.active || root.removing || root.snapping || entryAnim.running
            layer.smooth: true

            // Card content: header row, body text, and inline actions
            ColumnLayout {
                id: layout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPadding
                spacing: Theming.spacingSm

                // Header row: icon on left, text details in middle
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacing

                    NotificationIcon {
                        Layout.alignment: Qt.AlignTop
                        notifData: root.notifData
                        isCritical: root.isCritical
                        squircle: true
                    }

                    // Text column: app name meta row + summary + body
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        // Meta row: App Name in primary color, relative timestamp on the right
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacing

                            Text {
                                Layout.fillWidth: true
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
                                font.pixelSize: Theming.fontSizeSmallie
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

                        // Body text with markdown auto-detection and URL link activation
                        Text {
                            Layout.fillWidth: true
                            text: root.notifData ? root.notifData.body : ""
                            visible: text !== ""
                            color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            textFormat: (root.notifData && MarkdownDetect.isMarkdown(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                            onLinkActivated: function (link) {
                                if (link.startsWith("http://") || link.startsWith("https://"))
                                    Qt.openUrlExternally(link);
                            }
                        }
                    }
                }

                // Inline notification action buttons + dismiss button on the right
                RowLayout {
                    visible: notifActions.visible && root.isInteractive
                    Layout.fillWidth: true
                    Layout.topMargin: Theming.spacingSm
                    spacing: Theming.spacingSm

                    NotificationActions {
                        id: notifActions

                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        notifData: root.notifData
                        enabled: root.isInteractive
                    }

                    MatusButton {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: height
                        size: MatusButton.Size.XXS
                        showText: false
                        iconName: "close"
                        customColor: notifActions.btnColor
                        customTextColor: notifActions.labelColor
                        enabled: root.isInteractive
                        onClicked: root.dismissRequested()
                    }
                }
            }

            // Timeout progress indicator: shrinks as remaining time counts down
            MatusProgressIndicator {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: Theming.panelPadding
                anchors.rightMargin: Theming.panelPadding
                anchors.bottomMargin: Theming.spacingLg
                progress: root.notifData ? root.notifData.timeoutProgress : 1.0
                progressColor: root.isCritical ? Theming.error : Theming.primary
                trackColor: root.isCritical ? Theming.withAlpha(progressColor, Theming.opacityDisabled) : Theming.secondaryContainer
                visible: root.showProgressBar && (root.front || root.fanProgress > 0.3)
            }
        }
    }
}
