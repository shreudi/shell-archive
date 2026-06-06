import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    readonly property int panelWidth: 380
    // --- Section-aware panel positioning ---
    // _anchorSection is set in open() to the bar section currently containing
    // the "notificationToggle" widget (left / middle / right). All computed
    // properties below adapt to match which side the panel should anchor to.
    property string _anchorSection: "right"
    // Extra window width for bounce animation overshoot.
    //   right: buffer on left of content → window = panelWidth + buffer
    //   left:  buffer on right of content → window = panelWidth + buffer
    //   middle: buffer on both sides     → window = panelWidth + buffer * 2
    readonly property int _effectiveOvershoot: _anchorSection === "middle" ? _overshootBuffer * 2 : _overshootBuffer
    // Horizontal offset of the visible content rect within the wider window.
    //   right:  content pushed right by buffer (bounces rightward)
    //   left:   content flush left (bounces leftward)
    //   middle: content centered by buffer (bounces outward)
    readonly property int _contentX: _anchorSection === "right" || _anchorSection === "middle" ? _overshootBuffer : 0
    // Animation scale origin: the panel scales from the edge it anchors to.
    readonly property int _transformOrigin: _anchorSection === "right" ? Item.TopRight : _anchorSection === "left" ? Item.TopLeft : Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - 80);
    }
    property real _sessionMaxHeight: 500
    readonly property real _contentHeight: Math.max(0, _sessionMaxHeight - _overshootBuffer)
    property var _notifModel: []

    function _syncModel() {
        var active = [];
        var src = MatusNotificationService.notifications;
        for (var i = 0; i < src.length; i++) {
            if (!src[i].closed)
                active.push(src[i]);
        }
        root._notifModel = active;
    }

    function open() {
        if (!barWindow || isOpen)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("Notif", "Opening notification panel");
        _anchorSection = barWindow.getSectionForWidget("notificationToggle");
        listWindow.screen = screen;
        bgWindow.screen = screen;

        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;

        listWindow.WlrLayershell.margins.left = 0;
        listWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left") {
            listWindow.WlrLayershell.margins.left = marginSide;
        } else if (root._anchorSection === "right") {
            listWindow.WlrLayershell.margins.right = marginSide;
        } else if (root._anchorSection === "middle") {
            listWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.panelWidth, root._overshootBuffer);
        }

        var pY = barWindow.barBottomY + Theming.barPadding;
        listWindow.WlrLayershell.margins.top = pY;
        _sessionMaxHeight = Math.min(_maxHeight, 600 + root._overshootBuffer);
        _syncModel();
        bgWindow.visible = true;
        listWindow.visible = true;
        isOpen = true;
        Qt.callLater(function() {
            contentRect.forceActiveFocus();
        });
    }

    function close() {
        MatusLogger.log("Notif", "Closing notification panel");
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            listWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    Connections {
        function onCloseListRequested() {
            root.close();
        }

        target: MatusNotificationService
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:notifpanel:bg"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    PanelWindow {
        id: listWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:notifpanel"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: listWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.panelWidth + root._effectiveOvershoot
        implicitHeight: root._sessionMaxHeight

        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        Item {
            width: root.panelWidth + root._effectiveOvershoot
            height: root._contentHeight

            Rectangle {
                id: contentRect

                x: root._contentX
                width: root.panelWidth
                height: root._contentHeight
                radius: Theming.radiusLg
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: root._transformOrigin
                y: panelAnim.panelOffsetY
                layer.enabled: panelAnim._animating
                layer.smooth: panelAnim._animating
                focus: true
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                ColumnLayout {
                    id: panelLayout

                    anchors.fill: parent
                    anchors.margins: Theming.panelPadding
                    spacing: Theming.spacingMd

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        Text {
                            Layout.fillWidth: true
                            text: "Notifications"
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeLg
                            font.bold: true
                        }

                        Rectangle {
                            visible: MatusNotificationService.notificationCount > 0
                            height: Theming.fontSizeSm + Theming.spacingSm
                            radius: Theming.radiusSm
                            color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
                            implicitWidth: countText.implicitWidth + Theming.spacingMd * 2

                            Text {
                                id: countText

                                anchors.centerIn: parent
                                text: MatusNotificationService.notificationCount
                                color: Theming.primary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm
                                font.weight: Font.Medium
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: "delete_sweep"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSize
                            visible: MatusNotificationService.notificationCount > 0

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -Theming.spacingSm
                                cursorShape: Qt.PointingHandCursor
                                onClicked: MatusNotificationService.clearAll()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theming.outlineVariant
                    }

                    Item {
                        id: listContainer

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: MatusNotificationService.notificationCount > 0

                        ListView {
                            id: notifListView

                            anchors.fill: parent
                            spacing: Theming.spacing
                            clip: true
                            model: root._notifModel

                            delegate: NotificationCard {
                                width: ListView.view.width
                                onDismissClicked: {
                                    MatusNotificationService.dismissNotification(notifData);
                                }
                                onActionInvoked: {
                                    MatusNotificationService.closeListRequested();
                                }
                                onLinkClicked: {
                                    MatusNotificationService.closeListRequested();
                                }
                            }

                            add: Transition {
                                NumberAnimation {
                                    property: "opacity"
                                    from: 0
                                    to: 1
                                    duration: Theming.motionDurationFastEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastEffects
                                }

                                NumberAnimation {
                                    property: "height"
                                    from: 0
                                    duration: Theming.motionDurationFastSpatial
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastSpatial
                                }
                            }

                            remove: Transition {
                                NumberAnimation {
                                    property: "opacity"
                                    to: 0
                                    duration: Theming.motionDurationFastEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastEffects
                                }

                                NumberAnimation {
                                    property: "height"
                                    to: 0
                                    duration: Theming.plainDurationShort4
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastEffects
                                }
                            }

                            displaced: Transition {
                                NumberAnimation {
                                    property: "y"
                                    duration: Theming.motionDurationFastSpatial
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastSpatial
                                }
                            }

                            Connections {
                                function onNotificationAdded(notifData) {
                                    if (!notifData.closed)
                                        root._notifModel = [notifData].concat(root._notifModel);
                                }

                                function onNotificationRemoved(notifData) {
                                    var idx = root._notifModel.indexOf(notifData);
                                    if (idx >= 0) {
                                        var newList = root._notifModel.slice();
                                        newList.splice(idx, 1);
                                        root._notifModel = newList;
                                    }
                                }

                                target: MatusNotificationService
                            }
                        }
                    }

                    Item {
                        id: emptyState

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: MatusNotificationService.notificationCount === 0

                        Column {
                            anchors.centerIn: parent
                            spacing: Theming.spacingMd

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "notifications_off"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeXl
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "No notifications"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
                            }
                        }
                    }
                }
            }

            MouseArea {
                anchors.top: contentRect.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: root.close()
            }
        }
    }
}
