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
    property bool expanded: false
    property bool panelOpen: true
    readonly property real _detailContentHeight: detailLayout.implicitHeight
    property real _swipeX: 0
    readonly property real swipeThreshold: width * 0.3
    property bool _expanding: false

    signal dismissClicked
    signal actionInvoked
    signal linkClicked

    height: contentLayout.implicitHeight + Theming.spacing * 2
    clip: true
    onExpandedChanged: {
        _expanding = expanded;
    }
    onPanelOpenChanged: {
        if (!panelOpen)
            expanded = false;
    }

    Rectangle {
        id: contentCard

        x: root._swipeX
        width: root.width
        height: root.height
        radius: Theming.radius
        color: root.isCritical
            ? Theming.withAlpha(Theming.errorContainer, MatusConfig.layerTransparency)
            : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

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
                        color: root.contentColor
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        width: parent.width
                        text: root.notifData ? root.notifData.appName : ""
                        color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        visible: true
                    }
                }

                MatusIcon {
                    text: "expand_more"
                    color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeSm
                    transformOrigin: Item.Center
                    rotation: root.expanded ? 180 : 0

                    Behavior on rotation {
                        NumberAnimation {
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Theming.spacingSm
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.expanded = !root.expanded
                    }
                }

                MatusIcon {
                    text: "close"
                    color: Theming.withAlpha(root.contentColor, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeSm

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Theming.spacingSm
                        cursorShape: Qt.PointingHandCursor
                        onClicked: exitAnim.start()
                    }
                }
            }

            Item {
                id: detailContainer

                width: parent.width
                height: root.expanded ? root._detailContentHeight : 0
                clip: true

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
                        color: Theming.withAlpha(root.contentColor, Theming.opacitySecondary)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        wrapMode: Text.WordWrap
                        maximumLineCount: 5
                        elide: Text.ElideRight
                        textFormat: (root.notifData && /[<*_`#\[\]]/.test(root.notifData.body)) ? Text.MarkdownText : Text.RichText
                        onLinkActivated: function (link) {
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

                Behavior on height {
                    NumberAnimation {
                        duration: root._expanding ? Theming.motionDurationFastSpatial : Theming.plainDurationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root._expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.LeftButton
            propagateComposedEvents: true
            onClicked: function (mouse) {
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
                    exitAnim.start();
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

    ParallelAnimation {
        id: exitAnim

        onStopped: root.dismissClicked()

        NumberAnimation {
            target: root
            property: "_swipeX"
            to: root._swipeX < 0 ? -root.width * 1.5 : root.width * 1.5
            duration: Theming.plainDurationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.plainEasingStandardAccel
        }

        NumberAnimation {
            target: contentCard
            property: "opacity"
            to: 0
            duration: Theming.plainDurationMedium1
        }
    }

    Binding {
        target: contentCard
        property: "opacity"
        when: swipeHandler.active
        value: 1 - Math.min(1, Math.abs(root._swipeX) / root.width)
    }
}
