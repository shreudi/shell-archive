import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Notifications.Components

Item {
    id: root

    required property var modelData
    readonly property var notifData: modelData || null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    property bool expanded: false
    property bool panelOpen: true
    readonly property real _detailContentHeight: detailLayout.implicitHeight
    property real _swipeX: 0
    readonly property real swipeThreshold: width * 0.3
    property bool _expanding: false

    signal dismissClicked()
    signal actionInvoked()
    signal linkClicked()

    height: contentLayout.implicitHeight + Theming.spacing * 2
    clip: true
    x: _swipeX

    onExpandedChanged: {
        _expanding = expanded;
    }

    onPanelOpenChanged: {
        if (!panelOpen)
            expanded = false;
    }

    Rectangle {
        id: contentCard

        anchors.fill: parent
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
        border.width: root.isCritical ? 1 : 0
        border.color: Theming.error

        Rectangle {
            visible: root.isCritical
            anchors.fill: parent
            radius: parent.radius
            color: Theming.error
            opacity: 0.06
        }

        Column {
            id: contentLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            anchors.topMargin: Theming.spacing
            spacing: 0

            RowLayout {
                id: headerRow

                width: parent.width
                spacing: Theming.spacingMd

                NotificationIcon {
                    Layout.alignment: Qt.AlignVCenter
                    notifData: root.notifData
                    isCritical: root.isCritical
                }

                Column {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: root.expanded ? 1 : 2

                    Text {
                        width: parent.width
                        text: root.notifData ? root.notifData.summary : ""
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeLarge
                        font.weight: Theming.fontWeightDemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        width: parent.width
                        text: root.notifData ? root.notifData.appName : ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        visible: true
                    }
                }

                Text {
                    text: "expand_" + (root.expanded ? "less" : "more")
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeSm

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Theming.spacingSm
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
                        anchors.margins: -Theming.spacingSm
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismissClicked()
                    }
                }
            }

            Item {
                id: detailContainer

                width: parent.width
                height: root.expanded ? root._detailContentHeight : 0
                clip: true

                Behavior on height {
                    NumberAnimation {
                        duration: root._expanding ? Theming.motionDurationFastSpatial : Theming.plainDurationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root._expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
                    }
                }

                Column {
                    id: detailLayout

                    width: parent.width
                    spacing: Theming.spacing

                    Text {
                        id: bodyText

                        x: Theming.iconCircleSize + Theming.spacingMd
                        width: parent.width - x
                        topPadding: Theming.spacingSm
                        text: root.notifData ? root.notifData.body : ""
                        visible: text !== ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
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

                    NotificationActions {
                        x: Theming.iconCircleSize + Theming.spacingMd
                        width: parent.width - x
                        visible: root.notifData && root.notifData.actions && root.notifData.actions.length > 0
                        notifData: root.notifData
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
        duration: Theming.motionDurationFastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveFastSpatial
    }

    SequentialAnimation {
        id: _swipeDismissAnim

        property real to: root.width * 1.5

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "_swipeX"
                to: _swipeDismissAnim.to
                duration: Theming.plainDurationShort4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }

            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: Theming.plainDurationShort4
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
}
