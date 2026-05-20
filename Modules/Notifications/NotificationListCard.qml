import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.Core

Item {
    id: root

    required property var modelData
    readonly property var notifData: modelData || null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    property bool expanded: false
    readonly property real _collapsedHeight: Theming.rowHeight
    readonly property real _expandedHeight: {
        var h = _collapsedHeight;
        if (notifData && notifData.body && notifData.body !== "")
            h += bodyText.implicitHeight + Theming.spacingMd;

        if (expanded && notifData && notifData.actions && notifData.actions.length > 0)
            h += Theming.rowHeightSlim * 0.7 + Theming.spacingSm;

        return h + Theming.spacingMd;
    }
    property real _swipeX: 0
    readonly property real swipeThreshold: width * 0.3

    signal dismissClicked()
    signal actionInvoked()
    signal linkClicked()

    implicitHeight: expanded ? _expandedHeight : _collapsedHeight
    height: implicitHeight
    x: _swipeX
    clip: true

    Rectangle {
        id: contentCard

        anchors.fill: parent
        radius: Theming.radius
        color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, 0.3) : Theming.surfaceContainerHigh

        Rectangle {
            visible: root.isCritical
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 3
            radius: 1
            color: Theming.error
        }

        ColumnLayout {
            id: contentLayout

            anchors.fill: parent
            anchors.leftMargin: root.isCritical ? Theming.spacingMd + 3 : Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            anchors.bottomMargin: expanded ? Theming.spacingMd : 0
            spacing: expanded ? Theming.spacingSm : 0

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root._collapsedHeight
                spacing: Theming.spacingSm

                Item {
                    id: iconArea

                    Layout.preferredWidth: Theming.iconCircleSize
                    Layout.preferredHeight: Theming.iconCircleSize
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.width / 2
                        color: root.isCritical ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.primary, 0.12)

                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            visible: !!(root.notifData && root.notifData.image && root.notifData.image !== "")
                            source: root.notifData && root.notifData.image && root.notifData.image !== "" ? root.notifData.image : ""
                            fillMode: Image.PreserveAspectCrop
                            layer.enabled: true
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !root.notifData || !root.notifData.image || root.notifData.image === ""
                            text: root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?"
                            color: root.isCritical ? Theming.error : Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            font.weight: Font.Medium
                        }

                    }

                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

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

                    Text {
                        Layout.fillWidth: true
                        text: root.notifData ? root.notifData.appName : ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        visible: !root.expanded
                    }

                }

                Text {
                    text: "expand_" + (root.expanded ? "less" : "more")
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeSm

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.expanded = !root.expanded
                    }

                }

                Text {
                    text: "close"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeSm

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismissClicked()
                    }

                }

            }

            Text {
                id: bodyText

                Layout.fillWidth: true
                Layout.leftMargin: Theming.iconCircleSize + Theming.spacingSm
                text: root.notifData ? root.notifData.body : ""
                visible: root.expanded && text !== ""
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                wrapMode: Text.WordWrap
                maximumLineCount: 5
                elide: Text.ElideRight
                textFormat: Text.RichText
                onLinkActivated: function(link) {
                    if (link.startsWith("http://") || link.startsWith("https://"))
                        Qt.openUrlExternally(link);

                    root.linkClicked();
                }
            }

            Row {
                Layout.fillWidth: true
                Layout.leftMargin: Theming.iconCircleSize + Theming.spacingSm
                visible: !!(root.expanded && root.notifData && root.notifData.actions && root.notifData.actions.length > 0)
                spacing: Theming.spacingSm

                Repeater {
                    model: root.notifData && root.notifData.actions ? root.notifData.actions.length : 0

                    Rectangle {
                        property var action: root.notifData.actions[index]

                        height: Theming.rowHeightSlim * 0.7
                        radius: Theming.radiusPill
                        color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                        implicitWidth: actionLabel.implicitWidth + Theming.spacingMd * 2

                        Text {
                            id: actionLabel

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
                                if (parent.action) {
                                    parent.action.invoke();
                                    root.actionInvoked();
                                }
                            }
                        }

                    }

                }

            }

        }

        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.LeftButton
            propagateComposedEvents: true
            onClicked: function(mouse) {
                root.expanded = !root.expanded;
                mouse.accepted = false;
            }
        }

    }

    DragHandler {
        id: swipeHandler

        target: null
        xAxis.enabled: true
        yAxis.enabled: false
        onActiveChanged: {
            if (!active) {
                if (Math.abs(root._swipeX) > root.swipeThreshold) {
                    _swipeDismissAnim.to = root._swipeX > 0 ? root.width * 1.5 : -root.width * 1.5;
                    _swipeDismissAnim.start();
                } else {
                    _snapBackAnim.start();
                }
            }
        }
        onTranslationChanged: {
            root._swipeX = translation.x;
        }
    }

    NumberAnimation {
        id: _snapBackAnim

        target: root
        property: "_swipeX"
        to: 0
        duration: Theming.durationMedium1
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.easingStandardDecel
    }

    SequentialAnimation {
        id: _swipeDismissAnim

        property real to: root.width * 1.5

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "_swipeX"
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
            script: root.dismissClicked()
        }

    }

    Binding {
        target: root
        property: "opacity"
        when: swipeHandler.active
        value: 1 - Math.min(1, Math.abs(root._swipeX) / root.width)
    }

    Behavior on implicitHeight {
        enabled: root.expanded

        NumberAnimation {
            duration: Theming.durationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.easingStandardDecel
        }

    }

}
