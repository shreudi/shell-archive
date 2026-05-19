pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs.Core

T.Slider {
    id: root

    enum Variant {
        XXS,
        XS,
        S,
        M
    }

    enum IconMode {
        None,
        Inset,
        Swap
    }

    property int variant: MatusSlider.Variant.S
    property bool active: true
    property string icon: ""
    property int iconMode: MatusSlider.IconMode.None
    property bool iconClickable: false

    readonly property real _trackHeight: {
        switch (variant) {
        case MatusSlider.Variant.XXS:
            return Math.round(10 * Theming.paddingMultiplier);
        case MatusSlider.Variant.XS:
            return Math.round(16 * Theming.paddingMultiplier);
        case MatusSlider.Variant.S:
            return Math.round(24 * Theming.paddingMultiplier);
        case MatusSlider.Variant.M:
            return Math.round(40 * Theming.paddingMultiplier);
        default:
            return Math.round(24 * Theming.paddingMultiplier);
        }
    }

    readonly property real _shape: {
        switch (variant) {
        case MatusSlider.Variant.XXS:
        case MatusSlider.Variant.XS:
        case MatusSlider.Variant.S:
            return Theming.radiusSm;
        case MatusSlider.Variant.M:
            return Theming.radius;
        default:
            return Theming.radiusSm;
        }
    }

    readonly property real _handleSize: {
        switch (variant) {
        case MatusSlider.Variant.XXS:
            return Math.round(24 * Theming.paddingMultiplier);
        case MatusSlider.Variant.XS:
            return Math.round(32 * Theming.paddingMultiplier);
        case MatusSlider.Variant.S:
            return Math.round(44 * Theming.paddingMultiplier);
        case MatusSlider.Variant.M:
            return Math.round(52 * Theming.paddingMultiplier);
        default:
            return Math.round(44 * Theming.paddingMultiplier);
        }
    }

    readonly property int _iconSize: {
        switch (variant) {
        case MatusSlider.Variant.M:
            return Theming.iconSizeLg;
        default:
            return Theming.iconSizeSm;
        }
    }

    readonly property int _iconPadding: {
        switch (variant) {
        case MatusSlider.Variant.XXS:
            return Math.round(2 * Theming.spacingMultiplier);
        case MatusSlider.Variant.M:
            return Math.round(6 * Theming.spacingMultiplier);
        default:
            return Math.round(4 * Theming.spacingMultiplier);
        }
    }

    property real _animPosition: root.visualPosition

    readonly property real _thickness: pressed ? 2 : Math.max(Theming.radiusTrack, 3)

    readonly property real _handleGap: {
        if (variant === MatusSlider.Variant.XXS)
            return pressed ? Math.round(4 * Theming.paddingMultiplier) : Math.round(3 * Theming.paddingMultiplier);
        return pressed ? Math.round(7 * Theming.paddingMultiplier) : Math.round(6 * Theming.paddingMultiplier);
    }

    readonly property real _mainAvailable: (horizontal ? availableWidth : availableHeight) - (_handleGap * 2)

    readonly property real _filledLength: Math.max(0, _handleGap + (_animPosition * _mainAvailable) - (_thickness / 2 + _handleGap))

    readonly property real _emptyLength: Math.max(0, _handleGap + ((1 - _animPosition) * _mainAvailable) - (_thickness / 2 + _handleGap))

    readonly property real _handlePos: _handleGap + (_animPosition * _mainAvailable)

    readonly property color _activeColor: root.active ? Theming.primary : Theming.outlineVariant

    readonly property color _inactiveColor: Theming.surfaceContainerHighest

    readonly property color _disabledColor: Theming.outlineVariant

    signal iconClicked()

    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0

    implicitHeight: horizontal ? _handleSize : 200
    implicitWidth: horizontal ? 200 : _handleSize

    background: Item {
        width: root.availableWidth
        height: root.availableHeight
        x: root.leftPadding
        y: root.topPadding

        Loader {
            id: insetIconLoader

            z: 9
            active: root.iconMode === MatusSlider.IconMode.Inset
            visible: active
            width: root._iconSize
            height: root._iconSize
            x: root.horizontal ? root._iconPadding * 2 : (parent.width - width) / 2
            y: root.horizontal ? (parent.height - height) / 2 : parent.height - height - root._iconPadding * 2

            sourceComponent: Item {
                visible: root.icon !== "" && root._iconSize > 0

                Text {
                    text: root.icon
                    color: root.active && root.visualPosition > 0 ? Theming.primaryOn : Theming.surfaceVariantOn
                    font.pixelSize: root._iconSize
                    font.family: Theming.fontFamilyIcon

                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter

                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.iconClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (root.iconClickable) {
                            root.iconClicked();
                        }
                    }
                }
            }
        }

        Loader {
            id: iconLoader

            readonly property bool isSwapped: (root.visualPosition * root._mainAvailable) < root._handleSize

            z: 10
            active: root.iconMode === MatusSlider.IconMode.Swap
            visible: active
            width: root._iconSize
            height: root._iconSize
            x: root.horizontal ? (isSwapped ? (root.visualPosition * root._mainAvailable) + root._iconSize : root._iconPadding * 2) : (parent.width - width) / 2
            y: root.horizontal ? (parent.height - height) / 2 : (isSwapped ? parent.height - (root.visualPosition * root._mainAvailable) - (root._iconSize * 1.5) : parent.height - height - root._iconPadding * 2)

            sourceComponent: Item {
                visible: root.icon !== "" && root._iconSize > 0

                Text {
                    text: root.icon
                    color: iconLoader.isSwapped ? Theming.surfaceVariantOn : Theming.primaryOn
                    font.pixelSize: root._iconSize
                    font.family: Theming.fontFamilyIcon

                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.durationShort4
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.iconClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (root.iconClickable) {
                            root.iconClicked();
                        }
                    }
                }
            }

            Behavior on x {
                NumberAnimation {
                    duration: Theming.durationShort2
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on y {
                NumberAnimation {
                    duration: Theming.durationShort2
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            width: root.horizontal ? root._filledLength : root._trackHeight
            height: root.horizontal ? root._trackHeight : root._filledLength

            anchors.verticalCenter: root.horizontal ? parent.verticalCenter : undefined
            anchors.horizontalCenter: root.horizontal ? undefined : parent.horizontalCenter
            anchors.left: root.horizontal ? parent.left : undefined
            anchors.bottom: root.horizontal ? undefined : parent.bottom

            color: root.enabled ? root._activeColor : root._disabledColor

            topLeftRadius: root._shape
            bottomLeftRadius: root.horizontal ? root._shape : 2
            topRightRadius: root.horizontal ? 2 : root._shape
            bottomRightRadius: 2
        }

        Rectangle {
            width: root.horizontal ? root._emptyLength : root._trackHeight
            height: root.horizontal ? root._trackHeight : root._emptyLength

            anchors.verticalCenter: root.horizontal ? parent.verticalCenter : undefined
            anchors.horizontalCenter: root.horizontal ? undefined : parent.horizontalCenter
            anchors.right: root.horizontal ? parent.right : undefined
            anchors.top: root.horizontal ? undefined : parent.top

            color: root.enabled ? root._inactiveColor : root._disabledColor

            topLeftRadius: root.horizontal ? 2 : root._shape
            bottomLeftRadius: 2
            topRightRadius: root._shape
            bottomRightRadius: root.horizontal ? root._shape : 2
        }
    }

    handle: Rectangle {
        width: root.horizontal ? root._thickness : root._handleSize
        height: root.horizontal ? root._handleSize : root._thickness
        x: root.horizontal ? root._handlePos - (width / 2) : 0
        y: root.horizontal ? (root.availableHeight - height) / 2 : root._handlePos - (height / 2)
        color: root.enabled ? root._activeColor : root._disabledColor
        radius: width / 2

        Behavior on width {
            NumberAnimation {
                duration: Theming.durationShort3
                easing.type: Easing.OutQuad
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: Theming.durationShort3
                easing.type: Easing.OutQuad
            }
        }
    }

    Behavior on _animPosition {
        enabled: !pressed

        NumberAnimation {
            duration: Theming.durationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.easingStandardDecel
        }
    }

    HoverHandler {
        cursorShape: root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    }
}
