pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// MatusChip — Material 3 Expressive Compact Pill Chip
// Compact pill-shaped chip for filters, toggles, and status badges.
// Preserves its stadium pill shape when active (no squircle morph), morphing
// its radius only on press while retaining tactile hover/click scaling.
Rectangle {
    id: root

    enum Size {
        XXS,
        XS,
        S,
        M,
        L
    }

    // --- Public API ---
    property string iconName: ""
    property string text: ""
    property bool active: false
    property bool clickable: true
    property bool showIcon: true
    property bool showText: true
    property int textAlignment: Text.AlignLeft
    property int size: MatusChip.Size.XS
    property var customColor: null
    property var customTextColor: null
    property var customIconColor: null
    property real iconFill: root.active ? 1 : 0
    property bool nudgeOnHover: true
    property real hoverScale: 1.02
    property real pressScale: 0.97
    property real nudgeY: Math.round(-1.5 * Theming.paddingMultiplier)
    property var tone: null
    readonly property alias hovered: ma.containsMouse
    readonly property alias pressed: ma.containsPress

    // --- Sizing presets lookup table ---
    readonly property var sizeMetrics: ({
            [MatusChip.Size.XXS]: {
                height: Math.round(24 * Theming.paddingMultiplier),
                icon: Math.round(12 * Theming.fontMultiplier),
                font: Theming.fontSizeSmallest,
                pressedRadius: Math.round(4 * Theming.radiusMultiplier),
                padding: Theming.spacingSm
            },
            [MatusChip.Size.XS]: {
                height: Math.round(28 * Theming.paddingMultiplier),
                icon: Math.round(14 * Theming.fontMultiplier),
                font: Theming.fontSizeSmallest,
                pressedRadius: Math.round(4 * Theming.radiusMultiplier),
                padding: Math.round(10 * Theming.spacingMultiplier)
            },
            [MatusChip.Size.S]: {
                height: Math.round(32 * Theming.paddingMultiplier),
                icon: Theming.iconSizeSm,
                font: Theming.fontSizeSmallie,
                pressedRadius: Math.round(6 * Theming.radiusMultiplier),
                padding: Theming.spacingMd
            },
            [MatusChip.Size.M]: {
                height: Math.round(36 * Theming.paddingMultiplier),
                icon: Theming.iconSizeSm,
                font: Theming.fontSizeSmall,
                pressedRadius: Math.round(6 * Theming.radiusMultiplier),
                padding: Theming.spacingLg
            },
            [MatusChip.Size.L]: {
                height: Math.round(40 * Theming.paddingMultiplier),
                icon: Theming.iconSize,
                font: Theming.fontSizeNormal,
                pressedRadius: Math.round(8 * Theming.radiusMultiplier),
                padding: Theming.spacingLg
            }
        })
    readonly property var currentMetrics: sizeMetrics[root.size] ?? sizeMetrics[MatusChip.Size.XS]

    readonly property real sizeHeight: currentMetrics.height
    readonly property real sizeIconSize: currentMetrics.icon
    readonly property real sizeFontSize: currentMetrics.font
    readonly property real pressedRadius: currentMetrics.pressedRadius
    readonly property real contentPadding: currentMetrics.padding

    property real chipHeight: root.sizeHeight
    property real iconSize: root.sizeIconSize
    property bool ready: false
    readonly property real contentWidth: contentRow.implicitWidth + (root.contentPadding * 2)
    readonly property real stateOpacity: (root.clickable && root.enabled) ? (ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0) : 0

    // Stadium pill radius: stays height / 2 when active; morphs only on press
    readonly property real targetRadius: {
        if (root.clickable && root.enabled && ma.containsPress)
            return root.pressedRadius
        return root.height / 2
    }

    readonly property color effTextColor: {
        if (root.customTextColor !== null)
            return root.customTextColor
        if (root.active)
            return root.tone ? root.tone.accOn : Theming.primaryOn
        return Theming.surfaceOn
    }

    readonly property color effIconColor: {
        if (root.customIconColor !== null)
            return root.customIconColor
        if (root.customTextColor !== null)
            return root.customTextColor
        if (root.active)
            return root.tone ? root.tone.accOn : Theming.primaryOn
        return root.tone ? root.tone.acc : Theming.primary
    }

    signal clicked
    signal rightClicked

    implicitHeight: root.chipHeight
    implicitWidth: root.contentWidth
    topLeftRadius: root.targetRadius
    topRightRadius: root.targetRadius
    bottomLeftRadius: root.targetRadius
    bottomRightRadius: root.targetRadius
    color: {
        if (root.customColor !== null)
            return root.customColor
        if (root.active)
            return root.tone ? root.tone.acc : Theming.primary
        if (root.tone)
            return Theming.withAlpha(root.tone.pill, 0.88)
        return Theming.withAlpha(Theming.surfaceContainerHighest, 0.88)
    }
    opacity: root.enabled ? 1 : Theming.opacityDisabled
    scale: (root.clickable && root.nudgeOnHover && root.enabled) ? (ma.containsPress ? root.pressScale : (ma.containsMouse ? root.hoverScale : 1.0)) : 1.0
    transformOrigin: Item.Center

    Component.onCompleted: Qt.callLater(() => root.ready = true)

    transform: Translate {
        y: (root.clickable && root.nudgeOnHover && root.enabled) ? (ma.containsPress ? Math.round(1 * Theming.paddingMultiplier) : (ma.containsMouse ? root.nudgeY : 0)) : 0

        Behavior on y {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }
    }

    Behavior on scale {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.topLeftRadius
        color: Theming.withAlpha(root.effTextColor, root.stateOpacity)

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
        rippleColor: root.effTextColor
    }

    RowLayout {
        id: contentRow

        anchors.fill: parent
        anchors.leftMargin: root.contentPadding
        anchors.rightMargin: root.contentPadding
        spacing: Math.round(5 * Theming.spacingMultiplier)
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
                fill: root.iconFill
                color: root.effIconColor
                font.pixelSize: root.iconSize

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on fill {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }
        }

        MatusText {
            id: labelText

            visible: root.showText && root.text !== ""
            text: root.text
            color: root.effTextColor
            size: root.sizeFontSize
            weight: MatusText.Weight.Medium
            Layout.fillHeight: true
            elide: Text.ElideRight

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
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
        enabled: root.enabled && root.clickable
        hoverEnabled: root.clickable
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: (root.clickable && root.enabled) ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: function (mouse) {
            if (mouse.button === Qt.LeftButton)
                ripple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: function (mouse) {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked()
            } else {
                root.clicked()
            }
        }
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

    Behavior on implicitWidth {
        enabled: root.ready

        MatusAnim {
            type: MatusAnim.StandardSmall
        }
    }
}
