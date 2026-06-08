import QtQuick
import QtQuick.Layouts
import qs.Core

Item {
    id: root

    required property var modelData
    readonly property var notifData: modelData || null
    readonly property bool isCritical: notifData ? notifData.isCritical : false
    property bool expanded: false
    readonly property real _collapsedHeight: Theming.rowHeightTall
    readonly property real _expandedHeight: {
        var h = _collapsedHeight;
        if (notifData && notifData.body && notifData.body !== "")
            h += bodyText.implicitHeight + Theming.spacing;

        if (expanded && notifData && notifData.actions && notifData.actions.length > 0)
            h += Theming.rowHeight * 0.7 + Theming.spacingSm;

        return h + Theming.spacing;
    }
    property real _swipeX: 0
    readonly property real swipeThreshold: width * 0.3
    property bool _expanding: false

    signal dismissClicked()
    signal actionInvoked()
    signal linkClicked()

    height: expanded ? _expandedHeight : _collapsedHeight
    clip: true
    x: _swipeX
    onExpandedChanged: {
        _expanding = expanded;
    }

    Rectangle {
        id: contentCard

        anchors.fill: parent
        radius: Theming.radius
        color: root.isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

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
            anchors.topMargin: Theming.spacing
            anchors.bottomMargin: Theming.spacing
            spacing: expanded ? Theming.spacingSm : 0

            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingMd

                NotificationIcon {
                    Layout.alignment: root.expanded ? Qt.AlignTop : Qt.AlignVCenter
                    notifData: root.notifData
                    isCritical: root.isCritical
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: root.expanded ? 1 : 2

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

                    Text {
                        Layout.fillWidth: true
                        text: root.notifData ? root.notifData.appName : ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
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

            Text {
                id: bodyText

                Layout.fillWidth: true
                Layout.leftMargin: Theming.iconCircleSize + Theming.spacingMd
                Layout.topMargin: Theming.spacingSm
                text: root.notifData ? root.notifData.body : ""
                visible: root.expanded && text !== ""
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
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
                Layout.fillWidth: true
                Layout.leftMargin: Theming.iconCircleSize + Theming.spacingMd
                Layout.topMargin: Theming.spacing
                visible: root.expanded && root.notifData && root.notifData.actions && root.notifData.actions.length > 0
                notifData: root.notifData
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

    Behavior on height {
        NumberAnimation {
            duration: root._expanding ? Theming.motionDurationFastSpatial : Theming.plainDurationShort4
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
        }
    }
}
