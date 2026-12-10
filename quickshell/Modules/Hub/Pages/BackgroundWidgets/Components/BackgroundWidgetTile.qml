pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive connected widget card row shared by EditModeDrawer and Hub.
Rectangle {
    id: root

    // --- Public API ---
    property string name: ""
    property string subtitle: ""
    property string iconName: ""
    property bool isAdded: false
    property int subPageIdx: -1
    property var tone: null
    property bool first: false
    property bool last: false

    // --- Local State ---
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property var _hubTone: effTone
    readonly property color _acc: root.effTone ? root.effTone.acc : Theming.primary
    readonly property color _accOn: root.effTone ? root.effTone.accOn : Theming.primaryOn
    readonly property color _text: root.effTone ? root.effTone.on : Theming.surfaceOn
    readonly property color _textVariant: root.effTone ? Theming.withAlpha(root.effTone.on, 0.72) : Theming.surfaceVariantOn
    readonly property color _pillBg: root.effTone ? root.effTone.pill : Theming.surfaceContainerHighest
    readonly property color _pillOn: root.effTone ? root.effTone.on : Theming.surfaceOn
    readonly property real _outerRadius: Theming.radiusLg
    readonly property real _innerRadius: Theming.radiusSm
    readonly property real _pressRadius: Math.round(8 * Theming.radiusMultiplier)

    // --- Signals ---
    signal toggleAdded
    signal openSettings

    // --- Layout & Geometry ---
    Layout.fillWidth: true
    implicitHeight: Math.max(Theming.rowHeightTall, rowLayout.implicitHeight + Math.round(18 * Theming.paddingMultiplier))
    topLeftRadius: tileMa.containsPress ? root._pressRadius : (root.first ? root._outerRadius : root._innerRadius)
    topRightRadius: tileMa.containsPress ? root._pressRadius : (root.first ? root._outerRadius : root._innerRadius)
    bottomLeftRadius: tileMa.containsPress ? root._pressRadius : (root.last ? root._outerRadius : root._innerRadius)
    bottomRightRadius: tileMa.containsPress ? root._pressRadius : (root.last ? root._outerRadius : root._innerRadius)
    color: root.isAdded ? (root.effTone ? Theming.withAlpha(root._acc, 0.16) : Theming.withAlpha(Theming.primaryContainer, 0.65)) : (root.effTone ? root.effTone.well : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))
    scale: tileMa.containsPress ? 0.985 : (tileMa.containsMouse ? 1.008 : 1.0)
    transformOrigin: Item.Center
    z: (tileMa.containsMouse || settingsButton.hovered) ? 1 : 0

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

    // Hover & press state layer
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: Theming.withAlpha(root._acc, tileMa.containsPress ? Theming.opacityPress : (tileMa.containsMouse ? Theming.opacityHover : 0))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Click ripple
    MatusRipple {
        id: tileRipple

        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        rippleColor: root._acc
    }

    // Row click surface (kept below trailing settings button so tune clicks never toggle)
    MouseArea {
        id: tileMa

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            tileRipple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: root.toggleAdded()
    }

    RowLayout {
        id: rowLayout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        // Morphing Material 3 shape badge
        MaterialShapeIcon {
            iconName: root.iconName !== "" ? root.iconName : "widgets"
            iconSize: Theming.iconSizeSm
            padding: Math.round(9 * Theming.paddingMultiplier)
            active: root.isAdded
            leapOnActive: true
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.Cookie9Sided
            activeContainerColor: root._acc
            activeIconColor: root._accOn
            inactiveContainerColor: root._pillBg
            inactiveIconColor: root._textVariant
            Layout.alignment: Qt.AlignVCenter
        }

        // Title and optional status/count subtitle
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Math.round(1 * Theming.spacingMultiplier)

            MatusText {
                Layout.fillWidth: true
                text: root.name
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                color: root._text
                elide: Text.ElideRight
            }

            MatusText {
                Layout.fillWidth: true
                text: root.subtitle !== "" ? root.subtitle : (root.isAdded ? "Visible on desktop" : "Click to add")
                size: Theming.fontSizeSmallest
                color: root.isAdded ? root._acc : root._textVariant
                elide: Text.ElideRight
            }
        }

        // Compact status pill ("Added" / "+ Add")
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: statusRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
            height: Math.round(26 * Theming.paddingMultiplier)
            radius: height / 2
            color: root.isAdded ? root._acc : root._pillBg

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Row {
                id: statusRow

                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.isAdded ? "check" : "add"
                    font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                    color: root.isAdded ? root._accOn : root._pillOn
                }

                MatusText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.isAdded ? "Added" : "Add"
                    size: Theming.fontSizeSmallest
                    weight: MatusText.Weight.DemiBold
                    color: root.isAdded ? root._accOn : root._pillOn
                }
            }
        }

        // Trailing widget settings trigger
        MatusIconButton {
            id: settingsButton

            visible: root.subPageIdx >= 0
            Layout.alignment: Qt.AlignVCenter
            iconName: "tune"
            buttonSize: Math.round(32 * Theming.paddingMultiplier)
            iconSize: Theming.iconSizeSm
            tone: root.effTone
            bgColor: root._pillBg
            iconColor: root._pillOn
            rippleColor: root._acc
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.Cookie9Sided
            onClicked: root.openSettings()
        }
    }
}
