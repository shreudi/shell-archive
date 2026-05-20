import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.Core

PanelWindow {
    id: root

    property var notifData: null
    property int screenY: 0
    property int seq: 0
    property var barWindowRef: null
    property bool exiting: false
    readonly property bool hovered: cardMouseArea.containsMouse
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    readonly property int cardWidth: 380
    readonly property real swipeThreshold: cardWidth * 0.35
    readonly property int popupHeight: contentCard.implicitHeight

    signal exitFinished()
    signal dismissRequested()

    function _updateMargins() {
        if (!barWindowRef || !barWindowRef.screen)
            return ;

        var screenW = barWindowRef.screen.width;
        var topOffset = barWindowRef.implicitHeight + Theming.barPadding * 2 + screenY;
        root.WlrLayershell.margins.left = screenW - cardWidth - Theming.barPadding;
        root.WlrLayershell.margins.top = topOffset;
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

    WlrLayershell.namespace: "matushell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    anchors.top: true
    anchors.left: true
    visible: true
    onScreenYChanged: _updateMargins()
    onBarWindowRefChanged: _updateMargins()
    implicitWidth: cardWidth
    implicitHeight: contentCard.height
    Component.onCompleted: {
        contentItem.x = cardWidth;
        MatusLogger.log("Notif", "Popup entered: " + (notifData ? notifData.summary : ""));
        MatusLogger.log("Notif", "  barWindowRef=" + barWindowRef);
        MatusLogger.log("Notif", "  barWindowRef.screen=" + (barWindowRef ? barWindowRef.screen : "null"));
        MatusLogger.log("Notif", "  root.screen=" + root.screen);
        _updateMargins();
        MatusLogger.log("Notif", "  margins.left=" + root.WlrLayershell.margins.left + " margins.top=" + root.WlrLayershell.margins.top);
        MatusLogger.log("Notif", "  implicitWidth=" + root.implicitWidth + " implicitHeight=" + root.implicitHeight);
        entryTimer.start();
    }

    Item {
        id: contentItem

        width: cardWidth
        height: contentCard.height

        Rectangle {
            id: contentCard

            width: cardWidth
            height: layout.implicitHeight + Theming.spacingMd * 2
            radius: Theming.radiusLg
            color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, 0.95) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.95)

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
                        Layout.preferredWidth: Theming.iconCircleSize
                        Layout.preferredHeight: Theming.iconCircleSize

                        Rectangle {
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
                                    onClicked: root.startExit()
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
                        if (link.startsWith("http://") || link.startsWith("https://"))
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

        }

        MouseArea {
            id: cardMouseArea

            anchors.fill: contentCard
            z: -1
            hoverEnabled: true
            onEntered: {
                if (root.notifData)
                    root.notifData.pauseTimer();

            }
            onExited: {
                if (root.notifData && !root.exiting)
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
            if (!active && !root.exiting) {
                if (Math.abs(contentItem.x) > root.swipeThreshold)
                    root.startExit();
                else
                    contentItem.x = 0;
            }
        }
        onTranslationChanged: {
            if (!root.exiting)
                contentItem.x = translation.x;

        }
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
            MatusLogger.log("Notif", "barWindowRef.screen changed to: " + (barWindowRef ? barWindowRef.screen : "null"));
            root._updateMargins();
        }

        target: barWindowRef
        enabled: !!barWindowRef
    }

    Binding {
        target: root
        property: "screen"
        value: {
            var s = barWindowRef ? barWindowRef.screen : null;
            MatusLogger.log("Notif", "Binding evaluating screen=" + s);
            return s;
        }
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
        from: cardWidth
        to: 0
        duration: Theming.durationMedium2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.panelOpenEasing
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
            to: cardWidth * 2
            duration: Theming.durationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.easingStandardAccel
        }

        NumberAnimation {
            target: contentItem
            property: "opacity"
            to: 0
            duration: Theming.durationMedium1
        }

    }

    Behavior on screenY {
        enabled: !root.exiting

        NumberAnimation {
            duration: Theming.durationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.easingStandardDecel
        }

    }

}
