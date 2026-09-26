import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

Rectangle {
    id: root

    enum Size {
        XXS,
        XS,
        S,
        M,
        L,
        XL
    }

    property string iconName: ""
    property string text: ""
    property bool active: false
    property bool showIcon: true
    property bool showText: true
    property int textAlignment: Text.AlignLeft
    property int size: MatusButton.Size.M
    property var customColor: null
    property var customTextColor: null
    readonly property alias hovered: ma.containsMouse

    readonly property real _heightXxs: Math.round(28 * Theming.paddingMultiplier)
    readonly property real _heightXs: Math.round(32 * Theming.paddingMultiplier)
    readonly property real _heightS: Math.round(36 * Theming.paddingMultiplier)
    readonly property real _heightM: Math.round(40 * Theming.paddingMultiplier)
    readonly property real _heightL: Math.round(48 * Theming.paddingMultiplier)
    readonly property real _heightXl: Math.round(56 * Theming.paddingMultiplier)

    readonly property real _sizeHeight: {
        switch (root.size) {
        case MatusButton.Size.XXS:
            return root._heightXxs;
        case MatusButton.Size.XS:
            return root._heightXs;
        case MatusButton.Size.S:
            return root._heightS;
        case MatusButton.Size.L:
            return root._heightL;
        case MatusButton.Size.XL:
            return root._heightXl;
        default:
            return root._heightM;
        }
    }

    readonly property real _sizeIconSize: {
        switch (root.size) {
        case MatusButton.Size.XXS:
            return Math.round(14 * Theming.fontMultiplier);
        case MatusButton.Size.L:
            return Theming.iconSize;
        case MatusButton.Size.XL:
            return Theming.iconSizeMd;
        default:
            return Theming.iconSizeSm;
        }
    }

    readonly property real _sizeFontSize: {
        switch (root.size) {
        case MatusButton.Size.XXS:
        case MatusButton.Size.XS:
            return Theming.fontSizeSmallie;
        case MatusButton.Size.L:
            return Theming.fontSizeNormal;
        case MatusButton.Size.XL:
            return Theming.fontSizeLarge;
        default:
            return Theming.fontSizeSmall;
        }
    }

    readonly property real _pressedRadius: {
        switch (root.size) {
        case MatusButton.Size.XXS:
        case MatusButton.Size.XS:
        case MatusButton.Size.S:
            return Math.round(4 * Theming.radiusMultiplier);
        case MatusButton.Size.L:
        case MatusButton.Size.XL:
            return Math.round(8 * Theming.radiusMultiplier);
        default:
            return Math.round(6 * Theming.radiusMultiplier);
        }
    }

    readonly property real _squareRadius: {
        switch (root.size) {
        case MatusButton.Size.XXS:
        case MatusButton.Size.XS:
        case MatusButton.Size.S:
            return Math.round(8 * Theming.radiusMultiplier);
        case MatusButton.Size.L:
        case MatusButton.Size.XL:
            return Math.round(12 * Theming.radiusMultiplier);
        default:
            return Math.round(10 * Theming.radiusMultiplier);
        }
    }

    property real buttonHeight: root._sizeHeight
    property real iconSize: root._sizeIconSize
    property bool ready: false
    readonly property real contentWidth: contentRow.implicitWidth + Theming.spacingLg * 2
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0
    readonly property real _targetRadius: {
        if (ma.containsPress)
            return root._pressedRadius;

        if (root.active)
            return root._squareRadius;

        return root.height / 2;
    }

    signal clicked

    implicitHeight: root.buttonHeight
    implicitWidth: root.contentWidth
    topLeftRadius: root._targetRadius
    topRightRadius: root._targetRadius
    bottomLeftRadius: root._targetRadius
    bottomRightRadius: root._targetRadius
    color: root.customColor !== null ? root.customColor : (root.active ? Theming.primary : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))
    opacity: root.enabled ? 1 : Theming.opacityDisabled

    Component.onCompleted: Qt.callLater(() => ready = true)

    Rectangle {
        anchors.fill: parent
        radius: root.topLeftRadius
        color: {
            var baseColor = root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryOn : Theming.surfaceOn);
            return Theming.withAlpha(baseColor, root._stateOpacity);
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.topLeftRadius
        rippleColor: root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryOn : Theming.surfaceOn)
    }

    RowLayout {
        id: contentRow

        anchors.fill: parent
        anchors.leftMargin: Theming.spacingLg
        anchors.rightMargin: Theming.spacingLg
        spacing: Theming.spacingSm
        z: 1

        Item {
            id: leftSpacer

            Layout.fillWidth: true
            visible: root.textAlignment === Text.AlignHCenter || root.textAlignment === Text.AlignRight || (!root.showText || root.text === "")
        }

        Item {
            id: iconContainer

            visible: root.showIcon && root.iconName !== ""
            implicitWidth: root.iconSize
            Layout.fillHeight: true

            MatusIcon {
                id: iconText

                anchors.centerIn: parent
                text: root.iconName
                color: root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryOn : Theming.surfaceVariantOn)
                font.pixelSize: root.iconSize
            }
        }

        Text {
            id: labelText

            visible: root.showText && root.text !== ""
            text: root.text
            color: root.customTextColor !== null ? root.customTextColor : (root.active ? Theming.primaryOn : Theming.surfaceOn)
            font.family: Theming.fontFamily
            font.pixelSize: root._sizeFontSize
            font.variableAxes: Theming.fontAxesDemiBold
            Layout.fillHeight: true
            Layout.maximumWidth: Math.max(0, root.width - (root.showIcon && root.iconName !== "" ? root.iconSize + contentRow.spacing : 0) - Theming.spacingLg * 2)
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        Item {
            id: rightSpacer

            Layout.fillWidth: true
            visible: root.textAlignment === Text.AlignHCenter || root.textAlignment === Text.AlignLeft || (!root.showText || root.text === "")
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }

    Behavior on topLeftRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on topRightRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on bottomLeftRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on bottomRightRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    // Width morphs are utilitarian layout shifts — standard family, no bounce.
    Behavior on implicitWidth {
        enabled: root.ready

        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }
}
