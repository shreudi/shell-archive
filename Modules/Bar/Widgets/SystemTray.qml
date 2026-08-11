pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.SystemTray
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Components

Item {
    id: root

    // --- Section Awareness ---
    // Self-detects which bar section hosts the tray by scanning the layout
    // arrays for the "systemTray" id. Determines which way the items expand:
    // left section → expand right; right section → expand left; middle → split
    // at the pinned-center midpoint (mirrors MatusBarSection.midIndex math).
    readonly property string expandSide: {
        if (MatusConfig.barLeftLayout.indexOf("systemTray") >= 0)
            return "right";
        if (MatusConfig.barRightLayout.indexOf("systemTray") >= 0)
            return "left";

        var m = MatusConfig.barMiddleLayout;
        var i = m.indexOf("systemTray");
        if (i < 0)
            return "right";

        var mid = Math.floor(m.length / 2);
        if (m.length % 2 === 1)
            return i <= mid ? "left" : "right";

        return i < m.length / 2 ? "left" : "right";
    }

    LayoutMirroring.enabled: root.expandSide === "left"
    LayoutMirroring.childrenInherit: true

    // Arrow base rotation per expand side; +180° when expanded flips to point back.
    readonly property real arrowBaseAngle: root.expandSide === "right" ? 90 : 270

    // --- Layout State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property int padH: Math.round(Theming.spacingMd * s)
    // Tighter pill padding in compact mode (both arrow and items sides).
    readonly property int compactPad: Math.round(padH * 0.5)
    readonly property int padV: Math.round(Theming.spacingSm * s)
    readonly property int itemSpacing: Math.round(Theming.spacingSm * s)
    readonly property real targetWidth: {
        if (SystemTray.items.values.length === 0)
            return 0;

        var itemsWidth = SystemTray.items.values.length * (Theming.barPillHeight + itemSpacing) - itemSpacing;
        if (!MatusConfig.barTrayCompact)
            return itemsWidth + padH * 2;

        var arrowWidth = Theming.barPillHeight;
        return expanded ? (arrowWidth + itemSpacing + itemsWidth + compactPad * 2) : Theming.barPillHeight;
    }
    property real currentLeftMargin: {
        if (!MatusConfig.barTrayCompact)
            return padH;

        return expanded ? compactPad : 0;
    }
    property real arrowContainerWidth: {
        if (!MatusConfig.barTrayCompact)
            return Theming.iconSizeSm;

        return Theming.barPillHeight;
    }

    // --- Public State ---
    property bool expanded: false
    readonly property bool containsMouse: hoverHandler.hovered

    // --- Functions ---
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

    // Pill background fill
    Rectangle {
        id: bg

        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    HoverHandler {
        id: hoverHandler
    }

    // Content row: expand arrow (compact mode) + tray items
    Row {
        id: mainRow

        anchors.left: parent.left
        anchors.leftMargin: root.currentLeftMargin
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: root.itemSpacing

        // Compact-mode expand/collapse arrow toggle
        Item {
            id: expandArrowContainer

            visible: MatusConfig.barTrayCompact
            width: root.arrowContainerWidth
            height: parent.height

            // Arrow hover/press highlight
            Rectangle {
                id: expandHoverBg

                anchors.fill: parent
                radius: height / 2
                color: Theming.withAlpha(Theming.primary, ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0)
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

            MaterialShape {
                id: expandIcon

                anchors.centerIn: parent
                shapeString: "Arrow"
                color: Theming.primary
                implicitSize: Theming.iconSizeSm
                rotation: root.expanded ? root.arrowBaseAngle + 180 : root.arrowBaseAngle
                z: 1

                Behavior on rotation {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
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

        // Tray items row (collapses to zero width in compact mode)
        Row {
            id: itemsRow

            spacing: root.itemSpacing
            height: parent.height
            clip: true
            width: {
                var totalW = SystemTray.items.values.length * (Theming.barPillHeight + root.itemSpacing) - root.itemSpacing;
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
