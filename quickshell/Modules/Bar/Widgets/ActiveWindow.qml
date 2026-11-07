import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar.Components

// Active-window indicator: app class + window title, no icon.
// Clicking it toggles the ActiveWindow popout; the wrapping MatusBarGroup owns chrome.
MatusBarPillWidget {
    id: root

    // --- Local State ---
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property string appId: root.toplevel?.activated ? (root.toplevel.appId || "") : ""
    readonly property string title: root.toplevel?.activated ? (root.toplevel.title || "") : ""

    // Label alignment mapped from Hub config (applies when one line is wider than the other)
    readonly property int textAlign: {
        const a = MatusConfig.bar.widgets.activeWindow.alignment
        return a === "center" ? Text.AlignHCenter : a === "right" ? Text.AlignRight : Text.AlignLeft
    }

    onClicked: MatusOverlays.toggleActiveWindow(root)

    // Two-line label: dim app class above, prominent window title below.
    // Vertical shows a single window glyph instead (icon-only collapse).
    ColumnLayout {
        id: colLayout

        Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
        spacing: -Math.round(4 * Theming.spacingMultiplier)

        MatusIcon {
            visible: root.vertical
            Layout.alignment: Qt.AlignHCenter
            text: "web_asset"
            color: Theming.surfaceOn
            font.pixelSize: Theming.iconSize
        }

        MatusSwapText {
            Layout.fillWidth: !root.vertical
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            readonly property bool appOnly: MatusConfig.bar.widgets.activeWindow.showMode === "app"

            visible: !root.vertical && MatusConfig.bar.widgets.activeWindow.showMode !== "title"
            horizontalAlignment: root.textAlign
            verticalAlignment: Text.AlignVCenter
            size: appOnly ? Theming.fontSizeSmall : Theming.fontSizeSmallie
            color: appOnly ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            elide: Text.ElideRight
            text: root.appId || "Desktop"
        }

        MatusSwapText {
            Layout.fillWidth: !root.vertical
            Layout.maximumWidth: Math.round(180 * Theming.paddingMultiplier)
            Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            visible: !root.vertical && MatusConfig.bar.widgets.activeWindow.showMode !== "app"
            horizontalAlignment: root.textAlign
            verticalAlignment: Text.AlignVCenter
            size: Theming.fontSizeSmall
            color: Theming.surfaceOn
            elide: Text.ElideRight
            text: root.title || "Workspace " + (Hyprland.focusedWorkspace?.id ?? 1)
        }
    }
}
