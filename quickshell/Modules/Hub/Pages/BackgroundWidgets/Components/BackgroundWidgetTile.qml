pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes

// Material 3 Expressive connected widget row shared by EditModeDrawer and Hub.
MatusConnectedRow {
    id: root

    // --- Public API ---
    property string name: ""
    property string widgetSubtitle: ""
    property bool isAdded: false
    property int subPageIdx: -1

    // --- Local State ---
    readonly property int _actionSize: Math.round(32 * Theming.paddingMultiplier)

    // --- Signals ---
    signal toggleAdded
    signal openSettings

    // --- MatusConnectedRow Mapping ---
    Layout.fillWidth: true
    title: root.name
    subtitle: root.widgetSubtitle !== "" ? root.widgetSubtitle : (root.isAdded ? "Visible on desktop" : "Click to add")
    iconName: "widgets"
    active: root.isAdded
    color: root.isAdded ? (root.effTone ? Theming.withAlpha(root.effTone.acc, 0.16) : Theming.withAlpha(Theming.primaryContainer, 0.65)) : (root.effTone ? root.effTone.well : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))
    onClicked: root.toggleAdded()
    rightChildren: [
        MatusChip {
            Layout.alignment: Qt.AlignVCenter
            size: MatusChip.Size.S
            showIcon: false
            text: root.isAdded ? "Added" : "Add"
            textAlignment: Text.AlignHCenter
            active: root.isAdded
            tone: root.effTone
            onClicked: root.toggleAdded()
        },
        MatusIconButton {
            visible: root.subPageIdx >= 0
            Layout.alignment: Qt.AlignVCenter
            iconName: "tune"
            buttonSize: root._actionSize
            iconSize: Theming.iconSizeSm
            tone: root.effTone
            bgColor: root.effTone ? root.effTone.acc : root.active ? Theming.primary : Theming.surfaceContainerHighest
            iconColor: root.effTone ? root.effTone.accOn : root.active ? Theming.primaryOn : Theming.surfaceOn
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.Cookie9Sided
            onClicked: root.openSettings()
        }
    ]

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }
}
