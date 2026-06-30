pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.SystemTray
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar.Components

Item {
    id: root

    property bool expanded: false
    readonly property bool containsMouse: hoverHandler.hovered
    readonly property real _s: Theming.paddingMultiplier
    readonly property int _padH: Math.round(Theming.spacingMd * _s)
    readonly property int _padV: Math.round(Theming.spacingSm * _s)
    readonly property int _itemSpacing: Math.round(Theming.spacingSm * _s)
    readonly property real targetWidth: {
        if (SystemTray.items.values.length === 0)
            return 0;

        var basePadding = _padH * 2;
        var itemsWidth = SystemTray.items.values.length * (Theming.barPillHeight + _itemSpacing) - _itemSpacing;
        if (!MatusConfig.barTrayCompact)
            return itemsWidth + basePadding;

        var arrowWidth = Theming.barPillHeight;
        return expanded ? (arrowWidth + _itemSpacing + itemsWidth + basePadding) : Theming.barPillHeight;
    }
    property real currentLeftMargin: {
        if (!MatusConfig.barTrayCompact)
            return _padH;

        return expanded ? _padH : 0;
    }
    property real arrowContainerWidth: {
        if (!MatusConfig.barTrayCompact)
            return Theming.iconSizeSm;

        return Theming.barPillHeight;
    }

    function isAnyMenuOpen() {
        for (var i = 0; i < itemsRepeater.count; i++) {
            var widget = itemsRepeater.itemAt(i);
            if (widget && widget.popupOpen)
                return true;
        }
        return false;
    }

    implicitWidth: targetWidth
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight
    visible: SystemTray.items.values.length > 0
    onContainsMouseChanged: {
        if (containsMouse) {
            collapseTimer.stop();
            if (MatusConfig.barTrayCompact && !MatusConfig.barTrayClickExpand)
                root.expanded = true;
        } else {
            if (!MatusConfig.barTrayClickExpand)
                collapseTimer.start();
        }
    }
    Component.onCompleted: {
        MatusLogger.log("Tray", "SystemTray widget loaded. Active items count: " + SystemTray.items.values.length);
        for (var i = 0; i < SystemTray.items.values.length; i++) {
            var item = SystemTray.items.values[i];
            MatusLogger.log("Tray", "  - [" + i + "] id: " + item.id + " | title: " + item.title + " | icon: " + item.icon);
        }
    }

    Timer {
        id: collapseTimer

        interval: 150
        repeat: false
        onTriggered: {
            if (!root.containsMouse && !root.isAnyMenuOpen())
                root.expanded = false;
        }
    }

    Connections {
        function onValuesChanged() {
            MatusLogger.log("Tray", "SystemTray items changed. Total: " + SystemTray.items.values.length);
            for (var i = 0; i < SystemTray.items.values.length; i++) {
                var item = SystemTray.items.values[i];
                MatusLogger.log("Tray", "  - [" + i + "] id: " + item.id + " | title: " + item.title);
            }
        }

        target: SystemTray.items
    }

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    HoverHandler {
        id: hoverHandler
    }

    Row {
        id: mainRow

        anchors.left: parent.left
        anchors.leftMargin: root.currentLeftMargin
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: root._itemSpacing

        Item {
            id: expandArrowContainer

            visible: MatusConfig.barTrayCompact
            width: root.arrowContainerWidth
            height: parent.height

            Rectangle {
                id: expandHoverBg

                anchors.fill: parent
                radius: height / 2
                color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0)
                visible: color.a > 0

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort3
                    }
                }
            }

            MatusRipple {
                id: expandRipple

                anchors.fill: parent
                cornerRadius: parent.height / 2
                rippleColor: Theming.primary
            }

            Text {
                id: expandIcon

                anchors.centerIn: parent
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.fontSizeNormal
                text: root.expanded ? "keyboard_arrow_right" : "keyboard_arrow_left"
                color: Theming.primary
                z: 1

                Behavior on text {
                    SequentialAnimation {
                        NumberAnimation {
                            target: expandIcon
                            property: "opacity"
                            to: 0
                            duration: 75
                        }

                        PropertyAction {
                            target: expandIcon
                            property: "text"
                        }

                        NumberAnimation {
                            target: expandIcon
                            property: "opacity"
                            to: 1
                            duration: 75
                        }
                    }
                }
            }

            MouseArea {
                id: ma

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: function (mouse) {
                    expandRipple.triggerRipple(mouse.x, mouse.y);
                }
                onClicked: {
                    root.expanded = !root.expanded;
                }
            }
        }

        Row {
            id: itemsRow

            spacing: root._itemSpacing
            height: parent.height
            clip: true
            width: {
                var totalW = SystemTray.items.values.length * (Theming.barPillHeight + root._itemSpacing) - root._itemSpacing;
                if (!MatusConfig.barTrayCompact)
                    return totalW;

                return root.expanded ? totalW : 0;
            }
            opacity: {
                if (!MatusConfig.barTrayCompact)
                    return 1;

                return root.expanded ? 1 : 0;
            }

            Repeater {
                id: itemsRepeater

                model: SystemTray.items

                delegate: SystemTrayItemWidget {
                    required property var modelData

                    trayItemData: modelData
                    onPopupOpenChanged: {
                        if (!popupOpen && !root.containsMouse && !root.isAnyMenuOpen())
                            collapseTimer.start();
                    }
                }
            }

            Behavior on width {
                NumberAnimation {
                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastSpatial
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on currentLeftMargin {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on arrowContainerWidth {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }
}
