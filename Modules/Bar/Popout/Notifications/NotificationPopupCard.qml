import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Modules.Bar.Popout.Notifications.Components

Item {
    id: root

    // Slide-in popup toast card with swipe-to-dismiss, hover-to-pause timer, and timeout progress bar

    // --- Public API ---
    required property var modelData
    readonly property var notifData: modelData || null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property color contentColor: root.isCritical ? Theming.errorContainerOn : Theming.surfaceOn
    readonly property bool hovered: cardHoverHandler.hovered
    readonly property int cardWidth: 380
    readonly property real swipeThreshold: cardWidth * 0.35

    // --- Visual Config ---
    // Height is stable during exit (exit anim only touches x/opacity; hasTimeout depends on
    // effectiveTimeout, not remainingTime), so a plain binding avoids a self-referencing loop.
    readonly property bool showProgressBar: root.notifData && root.notifData.effectiveTimeout > 0 && root.notifData.remainingTime > 0
    readonly property bool hasTimeout: root.notifData && root.notifData.effectiveTimeout > 0
    readonly property real targetHeight: layout.implicitHeight + Theming.panelPaddingLg * 2 + (root.hasTimeout ? Theming.spacingLg : 0)

    // --- Swipe Geometry ---
    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, cardWidth)
    readonly property int rightSwipeBuffer: overshootBuffer

    // --- State ---
    property bool exiting: false
    property real dragX: 0
    property bool snapping: false

    signal exitFinished
    signal dismissRequested

    function startExit() {
        if (exiting)
            return;

        exiting = true;
        if (notifData)
            notifData.pauseTimer();

        exitAnim.start();
    }

    function forceExit() {
        exiting = true;
        visible = false;
        exitFinished();
    }

    implicitWidth: cardWidth + leftSwipeBuffer + rightSwipeBuffer
    implicitHeight: contentCard.height
    onHoveredChanged: {
        if (root.notifData) {
            if (hovered)
                root.notifData.pauseTimer();
            else if (!root.exiting)
                root.notifData.resumeTimer();
        }
    }
    Component.onCompleted: {
        contentItem.x = cardWidth + leftSwipeBuffer + rightSwipeBuffer;
        entryTimer.start();
    }

    // Sliding content wrapper — offset by swipe buffers for entry/exit animation travel
    Item {
        id: contentItem

        width: root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer
        height: contentCard.height

        // Card background with transparency, layer-enabled during gestures/anims
        Rectangle {
            id: contentCard

            x: root.leftSwipeBuffer
            width: root.cardWidth
            height: root.targetHeight
            radius: Theming.radiusLg
            color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.baseTransparency) : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.baseTransparency)
            layer.enabled: swipeHandler.active || root.exiting || root.snapping || entryAnim.running
            layer.smooth: true

            HoverHandler {
                id: cardHoverHandler
            }

            // Card content: header row, body text, and action buttons
            ColumnLayout {
                id: layout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPaddingLg
                spacing: Theming.spacing

                // Header: app icon + app name/timestamp + dismiss
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingMd

                    NotificationIcon {
                        Layout.alignment: Qt.AlignVCenter
                        notifData: root.notifData
                        isCritical: root.isCritical
                    }

                    // App name column: meta row + summary title
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        // Meta row: app name • "now"
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacing

                            Text {
                                Layout.fillWidth: true
                                text: root.notifData ? root.notifData.displayAppName : ""
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "\u2022"
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                            }

                            Text {
                                text: "now"
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.notifData ? root.notifData.summary : ""
                            color: root.contentColor
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            font.variableAxes: Theming.fontAxesDemiBold
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }

                // Body text with markdown auto-detection and link handling
                Text {
                    id: bodyText

                    Layout.fillWidth: true
                    Layout.leftMargin: Theming.iconCircleSize + Theming.spacingMd
                    text: root.notifData ? root.notifData.body : ""
                    visible: text !== ""
                    color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: (root.notifData && /(\*\*|__|~~|\[.+?\]\(.+?\)|`[^`]+`|^\s{0,3}#{1,6}\s|^\s{0,3}[-*+]\s)/m.test(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                    onLinkActivated: function (link) {
                        if (link.startsWith("http://") || link.startsWith("https://"))
                            Qt.openUrlExternally(link);
                    }
                }

                // Inline notification action buttons + dismiss on the right
                RowLayout {
                    visible: notifActions.visible
                    Layout.fillWidth: true
                    Layout.topMargin: Theming.spacing
                    spacing: Theming.spacing

                    NotificationActions {
                        id: notifActions

                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        notifData: root.notifData
                    }

                    MatusButton {
                        Layout.alignment: Qt.AlignVCenter
                        size: MatusButton.Size.XS
                        showText: false
                        iconName: "close"
                        customColor: notifActions.btnColor
                        customTextColor: notifActions.labelColor
                        onClicked: root.startExit()
                    }
                }
            }

            // Timeout progress bar — shrinks as remaining time decreases
            Rectangle {
                id: progressTrack

                height: 3
                radius: 1.5
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: Theming.panelPaddingLg
                anchors.rightMargin: Theming.panelPaddingLg
                anchors.bottomMargin: Theming.spacingMd
                color: Theming.withAlpha(root.isCritical ? Theming.error : Theming.primary, Theming.opacityHover)
                visible: root.showProgressBar

                Rectangle {
                    id: progressFill

                    height: parent.height
                    radius: parent.radius
                    anchors.left: parent.left
                    width: parent.width * (root.notifData ? root.notifData.timeoutProgress : 1)
                    color: root.isCritical ? Theming.error : Theming.primary

                    Behavior on width {
                        NumberAnimation {
                            duration: 100
                            easing.type: Easing.Linear
                        }
                    }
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
            if (!active && !root.exiting) {
                if (Math.abs(root.dragX) > root.swipeThreshold) {
                    root.startExit();
                } else {
                    root.snapping = true;
                    snapBackAnim.start();
                }
            }
        }
        onTranslationChanged: {
            if (!root.exiting && !root.snapping) {
                root.dragX = translation.x;
                contentItem.x = translation.x;
            }
        }
    }

    Binding {
        target: contentItem
        property: "opacity"
        value: 1 - Math.min(1, Math.max(0, -root.dragX) / root.cardWidth)
        when: !root.snapping
    }

    Connections {
        function onPopupExpired() {
            root.startExit();
        }

        function onCloseRequested() {
            root.startExit();
        }

        target: root.notifData
        enabled: !!root.notifData
    }

    // --- Animations ---
    Timer {
        id: entryTimer

        interval: 50
        onTriggered: entryAnim.start()
    }

    NumberAnimation {
        id: entryAnim

        target: contentItem
        property: "x"
        from: root.cardWidth + root.leftSwipeBuffer + root.rightSwipeBuffer
        to: 0
        duration: Theming.motionDurationFastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveDefaultSpatial
    }

    ParallelAnimation {
        id: snapBackAnim

        onStopped: {
            root.dragX = 0;
            root.snapping = false;
        }

        NumberAnimation {
            target: contentItem
            property: "x"
            to: 0
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

        NumberAnimation {
            target: contentItem
            property: "opacity"
            to: 1
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    ParallelAnimation {
        id: exitAnim

        onStopped: {
            root.dismissRequested();
            root.visible = false;
            root.exitFinished();
        }

        NumberAnimation {
            target: contentItem
            property: "x"
            // dismissed pop up always slide out right it looks nicer
            to: root.cardWidth * 2 + root.leftSwipeBuffer + root.rightSwipeBuffer
            duration: Theming.plainDurationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.plainEasingStandardAccel
        }

        NumberAnimation {
            target: contentItem
            property: "opacity"
            to: 0
            duration: Theming.plainDurationMedium1
        }
    }
}
