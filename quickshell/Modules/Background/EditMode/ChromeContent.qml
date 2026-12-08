pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Background.EditMode as EditMode

// Chrome visuals: dim panels framing the card plus the toolbar. Everything
// here is click-through except the toolbar (the window mask owns input).
Item {
    id: root

    readonly property alias toolbarItem: toolbar
    readonly property alias drawerItem: drawer
    readonly property alias menuItem: widgetMenu
    readonly property alias panelItem: widgetConfigPanel
    readonly property var geometry: MatusEditMode.viewport
    readonly property real progress: MatusEditMode.progress

    // Per-widget context menu
    EditWidgetMenu {
        id: widgetMenu
    }

    // Per-widget options panel, anchored beside the widget like the menu
    EditWidgetConfigPanel {
        id: widgetConfigPanel
    }

    // Floating widget catalog drawer on the right of the card
    EditModeDrawer {
        id: drawer

        progress: MatusEditMode.drawerProgress
    }

    EditModeToolbar {
        id: toolbar

        readonly property real cardBottom: root.geometry ? (root.geometry.y + root.geometry.height) : parent.height
        readonly property real targetY: Math.round(cardBottom + 16 * Theming.paddingMultiplier)

        progress: root.progress
        x: root.geometry ? Math.round(MatusEditMode.currentCardX + (root.geometry.width - width) / 2) : Math.round((parent.width - width) / 2)
        y: targetY + (1 - root.progress) * Math.round(10 * Theming.paddingMultiplier)
    }
}
