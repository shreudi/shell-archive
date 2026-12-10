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

        progress: root.progress
        x: Math.round((parent.width - width) / 2)
        // Clamp progress <= 1 so spatial overshoot never opens a gap at y = 0
        y: Math.round(-(1 - Math.min(1.0, root.progress)) * height)
    }
}
