import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

// Shared PanelWindow shell for OSD overlays.
// Encapsulates the namespace, layer, keyboard focus, top anchor, and screen binding.
// Inner content (MatusOsdProgress/MatusOsdText) is provided by the caller.
PanelWindow {
    id: root

    property var barWindowRef: null

    signal closeFinished

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: true
    margins.top: (barWindowRef ? barWindowRef.barBottomY : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd

    onVisibleChanged: if (!visible)
        closeFinished()

    Binding {
        target: root
        property: "screen"
        value: barWindowRef ? barWindowRef.screen : null
    }
}
