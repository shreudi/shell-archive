import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Core
import qs.Components.Visual

// Active-window indicator (end4 port): app class + window title, no icon (matches their horizontal layout).
// Display-only — no pill chrome, no MouseArea; the wrapping MatusBarGroup owns chrome.
Item {
    id: root

    // --- Local State ---
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property string appId: root.toplevel?.activated ? (root.toplevel.appId || "") : ""
    readonly property string title: root.toplevel?.activated ? (root.toplevel.title || "") : ""

    implicitWidth: colLayout.implicitWidth + Math.round(12 * Theming.paddingMultiplier) * 2
    implicitHeight: Theming.barPillHeight

    // Two-line label: dim app class above, prominent window title below (end4 horizontal layout).
    ColumnLayout {
        id: colLayout

        anchors.centerIn: parent
        spacing: -4

        MatusText {
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            size: Theming.fontSizeSmallie
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            elide: Text.ElideRight
            text: root.appId || "Desktop"
        }

        MatusText {
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            size: Theming.fontSizeSmall
            color: Theming.surfaceOn
            elide: Text.ElideRight
            text: root.title || "Workspace " + (Hyprland.focusedWorkspace?.id ?? 1)
        }
    }
}
