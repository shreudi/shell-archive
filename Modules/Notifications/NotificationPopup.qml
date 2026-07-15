import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual
import qs.Modules.Notifications.Components

Item {
    id: root

    required property var modelData
    readonly property var notifData: modelData || null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property color contentColor: root.isCritical ? Theming.errorContainerOn : Theming.surfaceOn
    property bool exiting: false
    property real _dragX: 0
    property bool _snapping: false
    readonly property bool hovered: cardHoverHandler.hovered
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property bool _showProgressBar: root.notifData && root.notifData.effectiveTimeout > 0 && root.notifData.remainingTime > 0
    readonly property bool _hasTimeout: root.notifData && root.notifData.effectiveTimeout > 0
    readonly property int cardWidth: 380
    readonly property real swipeThreshold: cardWidth * 0.35
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int _leftSwipeBuffer: Math.max(_overshootBuffer * 4, cardWidth)
    readonly property int _rightSwipeBuffer: _overshootBuffer
    // Height is stable during exit (exit anim only touches x/opacity, and _hasTimeout
    // depends on effectiveTimeout, not remainingTime), so a plain binding avoids the
    // self-referencing binding loop of `height: cond ? height : ...`.
    readonly property real _targetHeight: layout.implicitHeight + Theming.panelPadding * 2 + (root._hasTimeout ? Theming.spacingLg : 0)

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

    implicitWidth: cardWidth + _leftSwipeBuffer + _rightSwipeBuffer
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
        contentItem.x = cardWidth + _leftSwipeBuffer + _rightSwipeBuffer;
        entryTimer.start();
    }

    Item {
        id: contentItem

        width: root.cardWidth + root._leftSwipeBuffer + root._rightSwipeBuffer
        height: contentCard.height

        Rectangle {
            id: contentCard

            x: root._leftSwipeBuffer
            width: root.cardWidth
            height: root._targetHeight
            radius: Theming.radiusLg
            color: root.isCritical
                ? Theming.withAlpha(Theming.errorContainer, MatusConfig.baseTransparency)
                : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.baseTransparency)
            layer.enabled: swipeHandler.active || root.exiting || root._snapping || entryAnim.running
            layer.smooth: true

            HoverHandler {
                id: cardHoverHandler
            }

            ColumnLayout {
                id: layout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPadding
                spacing: Theming.spacingSm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingMd

                    NotificationIcon {
                        Layout.alignment: Qt.AlignVCenter
                        notifData: root.notifData
                        isCritical: root.isCritical
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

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

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusIcon {
                                text: "close"
                                color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                                font.pixelSize: Theming.iconSizeSm

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.startExit()
                                }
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

                Text {
                    id: bodyText

                    Layout.fillWidth: true
                    Layout.leftMargin: Theming.iconCircleSize + Theming.spacingMd
                    width: layout.width - (Theming.iconCircleSize + Theming.spacingMd)
                    text: root.notifData ? root.notifData.body : ""
                    visible: text !== ""
                    color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: (root.notifData && /[<*_`#\[\]]/.test(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                    onLinkActivated: function (link) {
                        if (link.startsWith("http://") || link.startsWith("https://"))
                            Qt.openUrlExternally(link);
                    }
                }

                NotificationActions {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theming.iconCircleSize + Theming.spacingMd
                    Layout.topMargin: Theming.spacingSm
                    notifData: root.notifData
                }
            }

            Rectangle {
                id: progressTrack

                height: 3
                radius: 1.5
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: Theming.panelPadding
                anchors.rightMargin: Theming.panelPadding
                anchors.bottomMargin: Theming.spacingMd
                color: Theming.withAlpha(root.isCritical ? Theming.error : Theming.primary, Theming.opacityHover)
                visible: root._showProgressBar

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

    DragHandler {
        id: swipeHandler

        target: null
        xAxis.enabled: true
        yAxis.enabled: false
        onActiveChanged: {
            if (!active && !root.exiting) {
                if (Math.abs(root._dragX) > root.swipeThreshold) {
                    root.startExit();
                } else {
                    root._snapping = true;
                    snapBackAnim.start();
                }
            }
        }
        onTranslationChanged: {
            if (!root.exiting && !root._snapping) {
                root._dragX = translation.x;
                contentItem.x = translation.x;
            }
        }
    }

    Binding {
        target: contentItem
        property: "opacity"
        value: 1 - Math.min(1, Math.max(0, -root._dragX) / root.cardWidth)
        when: !root._snapping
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

    Timer {
        id: entryTimer

        interval: 50
        onTriggered: entryAnim.start()
    }

    NumberAnimation {
        id: entryAnim

        target: contentItem
        property: "x"
        from: root.cardWidth + root._leftSwipeBuffer + root._rightSwipeBuffer
        to: 0
        duration: Theming.motionDurationFastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveDefaultSpatial
    }

    ParallelAnimation {
        id: snapBackAnim

        onStopped: {
            root._dragX = 0;
            root._snapping = false;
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
            to: root.cardWidth * 2 + root._leftSwipeBuffer + root._rightSwipeBuffer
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
