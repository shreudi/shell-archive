pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs.Core
import qs.Components.Visual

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
        Inset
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
            return Math.round(36 * Theming.paddingMultiplier);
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
            return Math.round(18 * Theming.paddingMultiplier);
        case MatusSlider.Variant.XS:
            return Math.round(28 * Theming.paddingMultiplier);
        case MatusSlider.Variant.S:
            return Math.round(36 * Theming.paddingMultiplier);
        case MatusSlider.Variant.M:
            return Math.round(44 * Theming.paddingMultiplier);
        default:
            return Math.round(36 * Theming.paddingMultiplier);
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

    readonly property bool _windowVisible: root.Window.window ? root.Window.window.visible : false

    property real _animPosition: _windowVisible ? root.visualPosition : 0.0

    readonly property real _remainingOpacity: Math.min(_emptyLength, 12) / 12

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

    readonly property color _inactiveColor: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency + 0.1) // should not be fully transparent, otherwise the track will be invisible when the slider is disabled

    readonly property color _disabledColor: Theming.outlineVariant

    signal iconClicked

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

                MatusIcon {
                    text: root.icon
                    color: root.active && root.visualPosition > 0 ? Theming.primaryOn : Theming.surfaceVariantOn
                    font.pixelSize: root._iconSize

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

        Rectangle {
            id: endDot

            visible: root.enabled && root.active
            width: Math.round(4 * Theming.paddingMultiplier * root._remainingOpacity)
            height: width
            radius: width / 2
            color: root._activeColor
            opacity: root._remainingOpacity

            anchors.verticalCenter: root.horizontal ? parent.verticalCenter : undefined
            anchors.horizontalCenter: root.horizontal ? undefined : parent.horizontalCenter
            anchors.right: root.horizontal ? parent.right : undefined
            anchors.top: root.horizontal ? undefined : parent.top
            anchors.rightMargin: root.horizontal ? Math.round(4 * Theming.paddingMultiplier * root._remainingOpacity) : 0
            anchors.topMargin: root.horizontal ? 0 : Math.round(4 * Theming.paddingMultiplier * root._remainingOpacity)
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
                duration: Theming.plainDurationShort3
                easing.type: Easing.OutQuad
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: Theming.plainDurationShort3
                easing.type: Easing.OutQuad
            }
        }
    }

    Behavior on _animPosition {
        enabled: !pressed

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    HoverHandler {
        cursorShape: root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    }
}
