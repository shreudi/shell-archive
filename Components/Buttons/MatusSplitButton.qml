pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Visual

Item {
    id: root

    enum Type {
        Filled,
        Tonal
    }

    enum Mode {
        TextAndIcon,
        TextOnly,
        IconOnly
    }

    property var model: []
    property int currentIndex: 0
    property int type: MatusSplitButton.Type.Filled
    property int mode: MatusSplitButton.Mode.TextAndIcon
    property bool menuOnTop: false
    // When true (default) clicking the left half also opens the menu — pure
    // dropdown behavior. When false, the left half only emits actionClicked()
    // and the chevron is the sole way to open the menu (true split semantics).
    property bool leftOpensMenu: true
    // 0 = auto-size (max of button width and 200px). Caller can override for
    // wider content. ponytail: proper text-metric measurement would need a
    // hidden measurer Repeater; fixed/clamped width is good enough for v1.
    property real menuWidth: 0
    property real customWidth: 0
    property real buttonHeight: Theming.rowHeightSlim
    property real fontSize: Theming.fontSizeNormal
    property real iconSize: Theming.iconSizeSm
    property bool expanded: false

    readonly property var _currentItem: model.length > currentIndex ? model[currentIndex] : null
    readonly property string _currentText: _itemText(_currentItem, true)
    readonly property string _currentIcon: _itemIcon(_currentItem, true)
    readonly property bool _showCurrentIcon: (mode === MatusSplitButton.Mode.TextAndIcon || mode === MatusSplitButton.Mode.IconOnly) && _currentIcon !== ""
    readonly property bool _showCurrentText: (mode === MatusSplitButton.Mode.TextAndIcon || mode === MatusSplitButton.Mode.TextOnly) && _currentText !== ""

    readonly property color _bg: type === MatusSplitButton.Type.Filled ? Theming.primary : Theming.secondaryContainer
    readonly property color _fg: type === MatusSplitButton.Type.Filled ? Theming.primaryOn : Theming.secondaryContainerOn
    readonly property color _disabledBg: Theming.withAlpha(Theming.surfaceOn, 0.12)
    readonly property color _disabledFg: Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)

    signal selected(int index)
    signal actionClicked

    function _mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    function _itemText(item, preferActive) {
        if (!item)
            return "";
        if (typeof item === "string")
            return item;
        return preferActive && item.activeText ? item.activeText : (item.text || "");
    }

    function _itemIcon(item, preferActive) {
        if (!item || typeof item !== "object")
            return "";
        return preferActive && item.activeIcon ? item.activeIcon : (item.icon || "");
    }

    implicitHeight: buttonHeight
    implicitWidth: row.implicitWidth + row.spacing
    width: customWidth > 0 ? customWidth : implicitWidth

    Row {
        id: row

        anchors.left: root.customWidth > 0 ? parent.left : undefined
        anchors.right: root.customWidth > 0 ? parent.right : undefined
        anchors.centerIn: root.customWidth > 0 ? undefined : parent
        spacing: 2

        // --- Left half (action / active display) ---
        Rectangle {
            id: leftHalf

            readonly property bool hovered: root.enabled && leftMouse.containsMouse && !leftMouse.containsPress

            width: root.customWidth > 0 ? (root.customWidth - rightHalf.width - row.spacing) : (leftContent.implicitWidth + Theming.spacingMd * 2)
            height: root.buttonHeight
            topLeftRadius: height / 2
            bottomLeftRadius: height / 2
            topRightRadius: Theming.radiusTrack
            bottomRightRadius: Theming.radiusTrack
            color: {
                if (!root.enabled)
                    return root._disabledBg;
                if (leftMouse.containsPress)
                    return root._mix(root._bg, root._fg, 0.7);
                if (leftMouse.containsMouse)
                    return root._mix(root._bg, root._fg, 0.87);
                return root._bg;
            }

            RowLayout {
                id: leftContent

                anchors.left: root.customWidth > 0 ? parent.left : undefined
                anchors.right: root.customWidth > 0 ? parent.right : undefined
                anchors.leftMargin: root.customWidth > 0 ? Theming.spacingMd : 0
                anchors.rightMargin: root.customWidth > 0 ? Theming.spacingMd : 0
                anchors.centerIn: root.customWidth > 0 ? undefined : parent
                anchors.verticalCenter: root.customWidth > 0 ? parent.verticalCenter : undefined
                spacing: Theming.spacingSm

                MatusIcon {
                    visible: root._showCurrentIcon
                    text: root._currentIcon
                    color: root.enabled ? root._fg : root._disabledFg
                    font.pixelSize: root.iconSize
                    Layout.alignment: Qt.AlignVCenter

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
                    }
                }

                Text {
                    visible: root._showCurrentText
                    text: root._currentText
                    color: root.enabled ? root._fg : root._disabledFg
                    font.family: Theming.fontFamily
                    font.pixelSize: root.fontSize
                    font.variableAxes: Theming.fontAxesDemiBold
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: root.customWidth > 0
                    elide: root.customWidth > 0 ? Text.ElideRight : Text.ElideNone
                    horizontalAlignment: Text.AlignHCenter

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
                    }
                }
            }

            MouseArea {
                id: leftMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: root.enabled
                onClicked: {
                    root.actionClicked();
                    if (root.leftOpensMenu)
                        root.expanded = !root.expanded;
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        // --- Right half (chevron toggle) ---
        Rectangle {
            id: rightHalf

            readonly property real fullRadius: height / 2

            width: root.buttonHeight
            height: root.buttonHeight
            // morph inner corners to pill when expanded (caelestia detail)
            topLeftRadius: root.expanded ? fullRadius : Theming.radiusTrack
            bottomLeftRadius: root.expanded ? fullRadius : Theming.radiusTrack
            topRightRadius: fullRadius
            bottomRightRadius: fullRadius
            color: {
                if (!root.enabled)
                    return root._disabledBg;
                if (rightMouse.containsPress)
                    return root._mix(root._bg, root._fg, 0.7);
                if (rightMouse.containsMouse)
                    return root._mix(root._bg, root._fg, 0.87);
                return root._bg;
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "expand_more"
                color: root.enabled ? root._fg : root._disabledFg
                font.pixelSize: root.iconSize
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: Theming.motionDurationDefaultSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveDefaultSpatial
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }

            MouseArea {
                id: rightMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: root.enabled
                onClicked: root.expanded = !root.expanded
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }

            Behavior on topLeftRadius {
                NumberAnimation {
                    duration: Theming.plainDurationShort3
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
                }
            }

            Behavior on bottomLeftRadius {
                NumberAnimation {
                    duration: Theming.plainDurationShort3
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingStandardDecel
                }
            }
        }
    }

    // --- Flyout menu ---
    // Gated by a Loader so the parent binding (rightHalf.QsWindow.contentItem)
    // never fires during PanelWindow creation — that reparenting mid-tree-walk
    // caused a recursive refWindow segfault. The menu only exists while expanded,
    // by which point the window is fully completed and stable.
    // Reparents to contentItem to escape inner clip (e.g. Settings Flickable).
    Loader {
        active: root.expanded
        visible: active

        sourceComponent: Component {
            Item {
                id: menuLayer

                parent: rightHalf.QsWindow.contentItem
                anchors.fill: parent
                z: 9999

                // Tracks geometry changes along the item chain (rightHalf → Flickable
                // contentItem → window contentItem) so the menu follows the button
                // during scroll, layout reflow, and window resize.
                TransformWatcher {
                    id: watcher

                    a: rightHalf.QsWindow.contentItem
                    b: rightHalf
                }

                // Full-screen dismiss handler
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: root.expanded = false
                }

                // Menu card
                Item {
                    id: menuCard

                    readonly property real _effectiveWidth: root.menuWidth > 0 ? root.menuWidth : Math.max(root.implicitWidth, _measuredContentWidth, 200)

                    // Hidden text measurer — finds the widest menu item text so
                    // the menu card is always wide enough to fit all items.
                    readonly property real _measuredContentWidth: widestText.implicitWidth + root.iconSize * 2 + Theming.spacingSm * 5

                    x: {
                        const _transform = watcher.transform; // force binding re-eval on transform change
                        var ci = rightHalf.QsWindow.contentItem;
                        if (!ci)
                            return 0;

                        var pos = rightHalf.mapToItem(ci, rightHalf.width, 0);
                        return Math.max(Theming.spacingSm, Math.min(pos.x - width, ci.width - width - Theming.spacingSm));
                    }
                    y: {
                        const _transform = watcher.transform; // force binding re-eval on transform change
                        var ci = rightHalf.QsWindow.contentItem;
                        if (!ci)
                            return 0;

                        var pos = rightHalf.mapToItem(ci, 0, root.menuOnTop ? 0 : rightHalf.height);
                        return root.menuOnTop ? pos.y - height - Theming.spacingSm : pos.y + Theming.spacingSm;
                    }
                    width: menuCard._effectiveWidth
                    height: menuContent.implicitHeight + Theming.spacingSm * 2
                    // Start hidden, animate open on creation (bindings evaluate to final
                    // value at creation time, so we drive the transition imperatively).
                    opacity: 0
                    transform: Scale {
                        id: menuScale

                        origin.y: root.menuOnTop ? menuCard.height : 0
                        yScale: 0.1

                        Behavior on yScale {
                            NumberAnimation {
                                duration: Theming.motionDurationFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theming.motionCurveFastSpatial
                            }
                        }
                    }
                    Component.onCompleted: {
                        menuCard.opacity = 1;
                        menuScale.yScale = 1;
                    }

                    Text {
                        id: widestText

                        visible: false
                        font.family: Theming.fontFamily
                        font.pixelSize: root.fontSize
                        font.variableAxes: Theming.fontAxesMedium
                        text: {
                            var widest = "";
                            for (var i = 0; i < root.model.length; i++) {
                                var t = typeof root.model[i] === "string" ? root.model[i] : (root.model[i].text || "");
                                if (t.length > widest.length)
                                    widest = t;
                            }
                            return widest;
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theming.radiusLg
                        color: Theming.surfaceContainer
                        // ponytail: no elevation/shadow for v1 — add RectangularShadow if the
                        // card reads as visually flat against the panel background.
                    }

                    Column {
                        id: menuContent

                        anchors.fill: parent
                        anchors.margins: Theming.spacingSm
                        spacing: 0

                        Repeater {
                            model: root.model

                            delegate: Rectangle {
                                id: menuItem

                                required property var modelData
                                required property int index

                                readonly property bool isSelected: index === root.currentIndex
                                readonly property bool isFirst: index === 0
                                readonly property bool isLast: index === root.model.length - 1
                                readonly property string _text: typeof modelData === "string" ? modelData : (modelData.text || "")
                                readonly property string _icon: typeof modelData === "object" && modelData.icon ? modelData.icon : ""

                                width: menuContent.width
                                height: root.buttonHeight
                                radius: isSelected ? Theming.radius : Theming.radiusSm
                                topLeftRadius: isFirst ? Theming.radiusMd : radius
                                topRightRadius: isFirst ? Theming.radiusMd : radius
                                bottomLeftRadius: isLast ? Theming.radiusMd : radius
                                bottomRightRadius: isLast ? Theming.radiusMd : radius
                                color: isSelected ? Theming.secondaryContainer : itemMouse.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theming.spacingMd
                                    anchors.rightMargin: Theming.spacingMd
                                    spacing: Theming.spacingSm

                                    MatusIcon {
                                        text: menuItem.isSelected ? "check" : ""
                                        color: Theming.secondaryContainerOn
                                        font.pixelSize: root.iconSize
                                        visible: menuItem.isSelected
                                    }

                                    MatusIcon {
                                        text: menuItem._icon
                                        color: menuItem.isSelected ? Theming.secondaryContainerOn : Theming.surfaceVariantOn
                                        font.pixelSize: root.iconSize
                                        visible: text !== ""
                                    }

                                    Text {
                                        text: menuItem._text
                                        color: menuItem.isSelected ? Theming.secondaryContainerOn : Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: root.fontSize
                                        font.variableAxes: Theming.fontAxesMedium
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: itemMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selected(menuItem.index);
                                        root.expanded = false;
                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.motionDurationFastEffects
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Theming.motionCurveFastEffects
                                    }
                                }

                                Behavior on radius {
                                    NumberAnimation {
                                        duration: Theming.plainDurationShort3
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Theming.plainEasingStandardDecel
                                    }
                                }
                            }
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
        }
    }
}
