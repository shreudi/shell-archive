import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core

PanelWindow {
    id: root

    property var notifData: null
    property int screenY: 0
    property int seq: 0
    property var barWindowRef: null
    property bool exiting: false
    readonly property bool hovered: cardHoverHandler.hovered
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property bool _showProgressBar: root.notifData && root.notifData.effectiveTimeout > 0 && root.notifData.remainingTime > 0
    readonly property bool _hasTimeout: root.notifData && root.notifData.effectiveTimeout > 0
    readonly property int cardWidth: 380
    readonly property real swipeThreshold: cardWidth * 0.35
    readonly property int popupHeight: contentCard.implicitHeight
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    // Extra left swipe buffer prevents clipping when swiping far left (fade-to-invisible).
    // Using cardWidth ensures the card can travel almost fully off-screen without clipping.
    readonly property int _leftSwipeBuffer: Math.max(_overshootBuffer * 4, cardWidth)
    readonly property int _rightSwipeBuffer: _overshootBuffer
    property real _dragX: 0
    property int _lastMarginScreenY: -1
    property bool _snapping: false

    signal exitFinished()
    signal dismissRequested()

    function _updateMargins() {
        if (!barWindowRef || !barWindowRef.screen)
            return ;

        var barW = barWindowRef._isFlat ? (barWindowRef.width * MatusConfig.barWidth / 100) : barWindowRef.width;
        var barLeft = barWindowRef._isFlat ? ((barWindowRef.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;
        var topOffset = barWindowRef.barBottomY + Theming.barPadding + screenY;
        var newRight = marginSide - _rightSwipeBuffer;
        var newTop = topOffset;
        root.WlrLayershell.margins.left = 0;
        if (newRight !== root.WlrLayershell.margins.right || newTop !== root.WlrLayershell.margins.top) {
            root.WlrLayershell.margins.right = newRight;
            root.WlrLayershell.margins.top = newTop;
        }
    }

    function _updateMarginsThrottled() {
        var currentY = Math.round(screenY);
        if (currentY !== _lastMarginScreenY) {
            _lastMarginScreenY = currentY;
            _updateMargins();
        }
    }

    function startExit() {
        if (exiting)
            return ;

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

    WlrLayershell.namespace: "matushell:notifpopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    anchors.top: true
    anchors.right: true
    visible: true
    onScreenYChanged: _updateMarginsThrottled()
    onBarWindowRefChanged: _updateMargins()

    onHoveredChanged: {
        if (root.notifData) {
            if (hovered)
                root.notifData.pauseTimer();
            else if (!root.exiting)
                root.notifData.resumeTimer();
        }
    }
    implicitWidth: cardWidth + _leftSwipeBuffer + _rightSwipeBuffer
    implicitHeight: contentCard.height + _overshootBuffer
    Component.onCompleted: {
        contentItem.x = cardWidth + _leftSwipeBuffer + _rightSwipeBuffer;
        _updateMargins();
        entryTimer.start();
    }

    Item {
        id: contentItem

        width: cardWidth + _leftSwipeBuffer + _rightSwipeBuffer
        height: contentCard.height + _overshootBuffer

        Rectangle {
            id: contentCard

            x: _leftSwipeBuffer
            width: cardWidth
            height: (root.exiting || (root.notifData && root.notifData.closed)) ? height : (layout.implicitHeight + Theming.panelPadding * 2 + (root._hasTimeout ? Theming.spacingLg : 0))
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.panelTransparency)
            border.width: root.isCritical ? 1 : 0
            border.color: Theming.error
            layer.enabled: swipeHandler.active || root.exiting || root._snapping || entryAnim.running
            layer.smooth: true

            HoverHandler {
                id: cardHoverHandler
            }

            Rectangle {
                visible: root.isCritical
                anchors.fill: parent
                radius: parent.radius
                color: Theming.error
                opacity: 0.06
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
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "\u2022"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                            }

                            Text {
                                text: "now"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Text {
                                text: "close"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamilyIcon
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
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            font.weight: Theming.fontWeightMedium
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }

                 Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theming.iconCircleSize + Theming.spacingMd
                    text: root.notifData ? root.notifData.body : ""
                    visible: text !== ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: Text.RichText
                    onLinkActivated: function(link) {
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
                anchors.bottomMargin: Theming.spacingLg
                color: Theming.withAlpha(root.isCritical ? Theming.error : Theming.primary, Theming.opacityHover)
                visible: root._showProgressBar

                Rectangle {
                    id: progressFill

                    height: parent.height
                    radius: parent.radius
                    anchors.left: parent.left
                    width: parent.width * (root.notifData ? root.notifData.timeoutProgress : 1.0)
                    color: root.isCritical ? Theming.error : Theming.primary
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

    Connections {
        function onScreenChanged() {
            root._updateMargins();
        }

        target: barWindowRef
        enabled: !!barWindowRef
    }

    Binding {
        target: root
        property: "screen"
        value: barWindowRef ? barWindowRef.screen : null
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
        from: cardWidth + _leftSwipeBuffer + _rightSwipeBuffer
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
            to: cardWidth * 2 + _leftSwipeBuffer + _rightSwipeBuffer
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

    Behavior on screenY {
        enabled: !root.exiting

        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.plainEasingStandardDecel
        }
    }
}
