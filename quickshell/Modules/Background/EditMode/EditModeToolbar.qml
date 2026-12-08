pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes

// Edit-mode toolbar pill: drawer toggle, section tabs, grid visibility toggle, undo/redo, Done.
Item {
    id: root

    // Animated edit-mode scalar driving the entrance
    property real progress: 0.0

    readonly property real itemHeight: Math.round(40 * Theming.paddingMultiplier)
    readonly property real pillPad: Math.round(6 * Theming.paddingMultiplier)
    readonly property real barHeight: itemHeight + pillPad * 2

    readonly property var _sectionTabs: [
        {
            id: "widgets",
            icon: "widgets",
            title: "Widgets",
            shape: MaterialShape.Shape.Cookie6Sided
        },
        {
            id: "bar",
            icon: "dock_to_bottom",
            title: "Bar",
            shape: MaterialShape.Shape.Pill
        },
        {
            id: "dock",
            icon: "bottom_drawer",
            title: "Dock",
            shape: MaterialShape.Shape.Cookie4Sided
        },
        {
            id: "wallpaper",
            icon: "wallpaper",
            title: "Wallpaper",
            shape: MaterialShape.Shape.SoftBurst
        },
        {
            id: "style",
            icon: "palette",
            title: "Style",
            shape: MaterialShape.Shape.Flower
        }
    ]

    readonly property int _activeTabIndex: {
        for (var i = 0; i < _sectionTabs.length; i++) {
            if (_sectionTabs[i].id === MatusEditMode.drawerSection)
                return i
        }
        return 0
    }

    implicitWidth: toolbarRow.width + root.pillPad * 2
    implicitHeight: root.barHeight
    width: implicitWidth
    height: implicitHeight
    opacity: root.progress
    scale: 0.92 + 0.08 * root.progress
    transformOrigin: Item.Top

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theming.shellSurface
    }

    Row {
        id: toolbarRow

        anchors.centerIn: parent
        spacing: Math.round(8 * Theming.spacingMultiplier)

        // Catalog / edit drawer toggle
        MatusIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "edit"
            buttonSize: root.itemHeight
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie12Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            iconColor: Theming.surfaceOn
            active: MatusEditMode.drawerOpen
            clickable: true
            onClicked: MatusEditMode.drawerOpen = !MatusEditMode.drawerOpen
        }

        // Section selector
        MatusTabStrip {
            anchors.verticalCenter: parent.verticalCenter
            animateReveal: false
            uniformTabWidths: false
            tabHeight: root.itemHeight - Math.round(8 * Theming.paddingMultiplier)
            pillPadding: Math.round(4 * Theming.paddingMultiplier)
            tabPaddingH: Math.round(12 * Theming.paddingMultiplier)
            trackColor: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
            activeColor: Theming.secondaryContainer
            activeContentColor: Theming.secondaryContainerOn
            inactiveContentColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            hoverColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
            activeTab: root._activeTabIndex
            tabs: root._sectionTabs
            onTabSelected: index => {
                var tab = root._sectionTabs[index]
                if (tab)
                    MatusEditMode.openCatalogue(tab.id)
            }
        }

        // Always show alignment grid toggle
        MatusIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: MatusConfig.backgroundWidgets.alwaysShowGrid ? "grid_on" : "grid_off"
            buttonSize: root.itemHeight
            iconSize: Theming.iconSizeSm
            iconColor: Theming.surfaceOn
            active: MatusConfig.backgroundWidgets.alwaysShowGrid
            clickable: true
            onClicked: {
                MatusConfig.backgroundWidgets.alwaysShowGrid = !MatusConfig.backgroundWidgets.alwaysShowGrid
                MatusLogger.log("Edit", "Always show grid " + (MatusConfig.backgroundWidgets.alwaysShowGrid ? "on" : "off"))
            }
        }

        // Undo / Redo group
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: historyRow.width + 2 * Math.round(4 * Theming.paddingMultiplier)
            height: root.itemHeight
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            Row {
                id: historyRow

                anchors.centerIn: parent
                spacing: Math.round(2 * Theming.spacingMultiplier)

                // Undo
                MatusIconButton {
                    iconName: "undo"
                    buttonSize: root.itemHeight - Math.round(6 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    bgColor: "transparent"
                    hoverColor: Theming.primary
                    iconColor: Theming.surfaceOn
                    hoverIconColor: Theming.primaryOn
                    rippleColor: Theming.surfaceOn
                    clickable: MatusEditMode.canUndo
                    opacity: MatusEditMode.canUndo ? 1.0 : Theming.opacityDisabled
                    onClicked: MatusEditMode.undo()
                }

                // Redo
                MatusIconButton {
                    iconName: "redo"
                    buttonSize: root.itemHeight - Math.round(6 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    bgColor: "transparent"
                    hoverColor: Theming.primary
                    iconColor: Theming.surfaceOn
                    hoverIconColor: Theming.primaryOn
                    rippleColor: Theming.surfaceOn
                    clickable: MatusEditMode.canRedo
                    opacity: MatusEditMode.canRedo ? 1.0 : Theming.opacityDisabled
                    onClicked: MatusEditMode.redo()
                }
            }
        }

        // Done
        MatusButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "check"
            text: "Done"
            size: MatusButton.Size.M
            customColor: Theming.primary
            customTextColor: Theming.primaryOn
            onClicked: MatusEditMode.closeEditMode()
        }
    }
}
