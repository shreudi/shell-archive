import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

// Shared PanelWindow shell for OSD overlays.
// Encapsulates the namespace, layer, keyboard focus, top anchor, and screen binding.
// Inner content (OsdProgress/OsdText) is provided by the caller.
PanelWindow {
    id: root

    property var barRef: null

    signal closeFinished

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: true
    margins.top: (root.barRef ? root.barRef.barBottomY : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd

    onVisibleChanged: if (!visible)
        closeFinished()

    Binding {
        target: root
        property: "screen"
        value: root.barRef ? root.barRef.screen : null
    }
}
