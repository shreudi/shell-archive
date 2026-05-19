import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.Components
import qs.Core

Item {
    id: root

    required property var notifData
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property int cardWidth: 380
    readonly property int swipeThreshold: cardWidth * 0.3
    property bool _entered: false
    property bool _exiting: false

    signal dismissRequested()

    function dismiss() {
        if (_exiting)
            return ;

        _exiting = true;
        notifData.pauseTimer();
        _exitAnim.start();
    }

    function _updateTime() {
        if (!notifData)
            return ;

        timeText.text = "now";
    }

    implicitWidth: cardWidth
    implicitHeight: contentCard.implicitHeight
    width: cardWidth
    x: cardWidth
    opacity: 0
    Component.onCompleted: {
        _enterAnim.start();
    }
    onOpacityChanged: {
        if (swipeTx.x === 0 && !_enterAnim.running && !_exitAnim.running) {
            var progress = Math.abs(swipeTx.x) / root.cardWidth;
            root.opacity = 1 - Math.min(1, progress);
        }
    }

    Rectangle {
        id: contentCard

        anchors.fill: parent
        radius: Theming.radiusLg
        color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, 0.95) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.95)
        implicitHeight: layout.implicitHeight + Theming.spacingMd * 2

        Rectangle {
            visible: root.isCritical
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 4
            radius: 2
            color: Theming.error
        }

        ColumnLayout {
            id: layout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingSm

            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Item {
                    id: iconArea

                    Layout.preferredWidth: Theming.iconCircleSize
                    Layout.preferredHeight: Theming.iconCircleSize

                    Rectangle {
                        id: iconBg

                        anchors.fill: parent
                        radius: parent.width / 2
                        color: root.isCritical ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.primary, 0.12)

                        Image {
                            // clipped circle via shader not needed — layer + radius handles it

                            id: notifImage

                            anchors.fill: parent
                            anchors.margins: 2
                            visible: root.notifData && root.notifData.image && root.notifData.image !== ""
                            source: visible ? root.notifData.image : ""
                            fillMode: Image.PreserveAspectCrop
                            layer.enabled: true

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.width / 2
                                color: "transparent"
                                border.width: 0
                                clip: true
                            }

                            layer.effect: Item {
                            }

                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !notifImage.visible && root.notifData
                            text: {
                                if (!root.notifData || !root.notifData.appIcon)
                                    return root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?";

                                return "";
                            }
                            color: root.isCritical ? Theming.error : Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeMd
                            font.weight: Font.Medium
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !notifImage.visible && root.notifData && root.notifData.appIcon && root.notifData.appIcon !== ""
                            text: root.notifData ? root.notifData.appIcon : ""
                            color: root.isCritical ? Theming.error : Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSize
                        }

                    }

                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        Text {
                            id: appNameText

                            Layout.fillWidth: true
                            text: root.notifData ? root.notifData.displayAppName : ""
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "•"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                        }

                        Text {
                            id: timeText

                            text: "now"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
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
                                onClicked: root.dismiss()
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theming.durationShort3
                                }

                            }

                        }

                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.notifData ? root.notifData.summary : ""
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSize
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                }

            }

            Text {
                Layout.fillWidth: true
                text: root.notifData ? root.notifData.body : ""
                visible: text !== ""
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.RichText
                onLinkActivated: function(link) {
                    Qt.openUrlExternally(link);
                }
            }

            Row {
                Layout.fillWidth: true
                Layout.topMargin: Theming.spacingSm
                visible: root.notifData && root.notifData.actions && root.notifData.actions.length > 0
                spacing: Theming.spacingSm
                layoutDirection: Qt.LeftToRight

                Repeater {
                    model: root.notifData && root.notifData.actions ? root.notifData.actions.length : 0

                    Rectangle {
                        property var action: root.notifData.actions[index]

                        height: Theming.rowHeightSlim * 0.7
                        radius: Theming.radiusPill
                        color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                        implicitWidth: actionText.implicitWidth + Theming.spacingMd * 2

                        Text {
                            id: actionText

                            anchors.centerIn: parent
                            text: parent.action ? parent.action.text : ""
                            color: Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (parent.action)
                                    parent.action.invoke();

                            }
                        }

                    }

                }

            }

        }

        MouseArea {
            id: cardMouseArea

            anchors.fill: parent
            z: -1
            hoverEnabled: true
            onEntered: {
                if (root.notifData)
                    root.notifData.pauseTimer();

            }
            onExited: {
                if (root.notifData && !root._exiting)
                    root.notifData.resumeTimer();

            }
        }

    }

    DragHandler {
        id: swipeHandler

        property real _totalTranslation: 0

        target: null
        xAxis.enabled: true
        yAxis.enabled: false
        onActiveChanged: {
            if (!active) {
                if (Math.abs(swipeTx.x) > root.swipeThreshold) {
                    _swipeDismissAnim.to = swipeTx.x > 0 ? root.cardWidth * 1.5 : -root.cardWidth * 1.5;
                    _swipeDismissAnim.start();
                } else {
                    _snapBackAnim.start();
                }
            }
        }
        onTranslationChanged: {
            swipeTx.x = translation.x;
        }
    }

    NumberAnimation {
        id: _snapBackAnim

        target: swipeTx
        property: "x"
        to: 0
        duration: Theming.durationMedium1
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.easingStandardDecel
    }

    SequentialAnimation {
        id: _swipeDismissAnim

        property real to: root.cardWidth * 1.5

        ParallelAnimation {
            NumberAnimation {
                target: swipeTx
                property: "x"
                to: _swipeDismissAnim.to
                duration: Theming.durationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.easingStandardAccel
            }

            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: Theming.durationMedium1
            }

        }

        ScriptAction {
            script: root.dismissRequested()
        }

    }

    NumberAnimation {
        id: _enterAnim

        target: root
        property: "x"
        from: root.cardWidth
        to: 0
        duration: Theming.durationMedium2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.panelOpenEasing
        onStarted: root.opacity = 1
        onFinished: root._entered = true
    }

    ParallelAnimation {
        id: _exitAnim

        onFinished: root.dismissRequested()

        NumberAnimation {
            target: root
            property: "x"
            to: root.cardWidth
            duration: Theming.durationMedium3
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.panelCloseEasing
        }

        NumberAnimation {
            target: root
            property: "opacity"
            to: 0
            duration: Theming.durationMedium3
        }

    }

    Connections {
        function onCloseRequested() {
            root.dismiss();
        }

        target: root.notifData
    }

    Timer {
        id: timeUpdater

        interval: 30000
        running: true
        repeat: true
        onTriggered: {
            _updateTime();
        }
    }

    Binding {
        target: root
        property: "opacity"
        when: swipeHandler.active
        value: 1 - Math.min(1, Math.abs(swipeTx.x) / root.cardWidth)
    }

    transform: Translate {
        id: swipeTx

        x: 0

        Behavior on x {
            enabled: false
        }

    }

}
