pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Modules.Background.EditMode as EditMode

// Fullscreen edit-mode chrome on Overlay. Click-through everywhere except the
// toolbar, drawer, widget menu, and config panel (input mask), so the
// transformed widget canvas beneath (raised to Top) stays draggable.
PanelWindow {
    id: chromeWindow

    // v1 edits the primary screen only
    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    color: "transparent"
    visible: MatusEditMode.presented
    WlrLayershell.namespace: "matushell:editmode"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ((MatusEditMode.active || MatusEditMode._focusHeld) && !MatusEditMode.confirmOpen) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    mask: Region {
        Region {
            item: chromeContent.toolbarItem
        }

        Region {
            item: chromeContent.drawerItem
        }

        Region {
            item: chromeContent.menuItem
        }

        Region {
            item: chromeContent.panelItem
        }
    }

    // Base hover sink (gotchas §14)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
    }

    // Esc exits through the ladder; Ctrl+Z / Ctrl+Shift+Z walk history
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (!MatusEditMode.active)
                return
            if (event.key === Qt.Key_Escape) {
                event.accepted = MatusEditMode.escapePressed()
            } else if (event.key === Qt.Key_Z && (event.modifiers & Qt.ControlModifier)) {
                event.accepted = true
                if (event.modifiers & Qt.ShiftModifier)
                    MatusEditMode.redo()
                else
                    MatusEditMode.undo()
            }
        }
    }

    EditMode.ChromeContent {
        id: chromeContent

        anchors.fill: parent
    }
}
