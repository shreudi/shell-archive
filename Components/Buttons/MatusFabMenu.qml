pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes

// FAB menu: circular icon button that expands a vertical stack of pill action
// items above it (M3 speed dial). The component's footprint stays fab-sized —
// the menu floats as an overlay right-pinned to the FAB's right edge (items
// grow leftward), so consumers embedding it in sized surfaces (e.g. a masked
// PanelWindow) must reserve menuWidth/menuHeight space themselves.
Item {
    id: root

    // --- Public API ---
    property var model: []
    property bool expanded: false
    property string iconName: "menu"
    property int fabSize: Math.round(48 * Theming.paddingMultiplier)
    property int restShape: MaterialShape.Shape.Square
    property int morphShape: MaterialShape.Shape.Circle
    property int itemHeight: Math.round(38 * Theming.paddingMultiplier)
    property int buttonSize: MatusButton.Size.M

    // Menu overlay extents — consumers must reserve this space themselves
    // (the implicit size ignores the column increase)
    readonly property real menuWidth: menuCol.implicitWidth
    readonly property real menuHeight: menuCol.implicitHeight

    signal selected(int index)

    implicitWidth: fab.width
    implicitHeight: fab.height

    // FAB circle (should not have layer transparency)
    MatusIconButton {
        id: fab

        anchors.bottom: parent.bottom
        anchors.right: parent.right
        buttonSize: root.fabSize
        iconSize: Theming.iconSizeMd
        iconName: root.expanded ? "close" : root.iconName
        customBgColor: root.expanded ? Theming.primary : Theming.primaryContainer
        customHover: root.expanded ? Theming.mix(Theming.primaryOn, Theming.primary, Theming.opacityHover) : Theming.mix(Theming.primaryContainerOn, Theming.primaryContainer, Theming.opacityHover)
        iconColor: root.expanded ? Theming.primaryOn : Theming.primaryContainerOn
        customRipple: root.expanded ? Theming.primaryOn : Theming.primary
        restShape: root.restShape
        morphShape: root.morphShape
        engage: MatusIconButton.Engage.Morph
        onClicked: root.expanded = !root.expanded
        active: root.expanded
    }

    // Expanding action menu (right edge pinned directly above the FAB's right
    // edge; items hug content and pin right so their pill ends stay flush)
    ColumnLayout {
        id: menuCol

        anchors.right: fab.right
        anchors.bottom: fab.top
        anchors.bottomMargin: Theming.spacingLg
        spacing: Theming.spacingSm
        enabled: root.expanded

        Repeater {
            id: menuRepeater

            model: root.model

            FabMenuItem {
                Layout.alignment: Qt.AlignRight

                onClicked: {
                    root.expanded = false;
                    root.selected(index);
                }
            }
        }
    }

    component FabMenuItem: MatusButton {
        id: menuItem

        required property var modelData
        required property int index

        property real offsetY: root.expanded ? 0 : 15 * Theming.paddingMultiplier

        buttonHeight: root.itemHeight
        iconName: menuItem.modelData.icon
        text: menuItem.modelData.label
        size: root.buttonSize

        customColor: Theming.primary
        customTextColor: Theming.primaryOn

        // Individual item visibility and position based on FAB state
        opacity: root.expanded ? 1.0 : 0.0
        visible: opacity > 0
        transform: Translate {
            y: menuItem.offsetY
        }

        // Staggered fade animation (Bottom to Top on open, Top to Bottom on close).
        // Effects on fade always
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation {
                    duration: root.expanded ? (menuRepeater.count - 1 - menuItem.index) * 40 : menuItem.index * 30
                }
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Staggered slide animation per button
        Behavior on offsetY {
            SequentialAnimation {
                PauseAnimation {
                    duration: root.expanded ? (menuRepeater.count - 1 - menuItem.index) * 40 : menuItem.index * 30
                }
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }
}
