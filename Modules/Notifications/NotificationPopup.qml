import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.Core

Item {
    id: root

    property var notifData: null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property int cardWidth: 380
    readonly property real swipeThreshold: cardWidth * 0.3
    readonly property real nonAnimHeight: contentCard.implicitHeight
    property bool _exiting: false

    signal dismissRequested()

    implicitWidth: cardWidth
    implicitHeight: contentCard.implicitHeight
    width: cardWidth
    x: cardWidth
    clip: true
    Component.onCompleted: {
        root.x = 0;
        if (notifData)
            notifData.pauseTimer();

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
                            id: notifImage

                            anchors.fill: parent
                            anchors.margins: 2
                            visible: !!(root.notifData && root.notifData.image && root.notifData.image !== "")
                            source: root.notifData && root.notifData.image && root.notifData.image !== "" ? root.notifData.image : ""
                            fillMode: Image.PreserveAspectCrop
                            layer.enabled: true

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.width / 2
                                color: "transparent"
                                border.width: 0
                                clip: true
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
                            text: "\u2022"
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
                                onClicked: root.dismissRequested()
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

        target: null
        xAxis.enabled: true
        yAxis.enabled: false
        onActiveChanged: {
            if (!active && !root._exiting) {
                if (Math.abs(root.x) > root.swipeThreshold) {
                    root._exiting = true;
                    if (root.notifData)
                        root.notifData.pauseTimer();

                    root.dismissRequested();
                } else {
                    root.x = 0;
                }
            }
        }
        onTranslationChanged: {
            if (!root._exiting)
                root.x = translation.x;

        }
    }

    Timer {
        id: timeUpdater

        interval: 30000
        running: true
        repeat: true
        onTriggered: {
            timeText.text = "now";
        }
    }

    Connections {
        function onPopupExpired() {
            if (!root._exiting) {
                root._exiting = true;
                root.dismissRequested();
            }
        }

        function onCloseRequested() {
            if (!root._exiting) {
                root._exiting = true;
                root.dismissRequested();
            }
        }

        target: root.notifData
    }

    Behavior on x {
        enabled: !swipeHandler.active && !root._exiting

        NumberAnimation {
            duration: Theming.durationMedium2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.panelOpenEasing
        }

    }

}
