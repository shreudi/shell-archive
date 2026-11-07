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
    readonly property bool isBottom: barRef ? barRef.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool isVertical: barRef ? barRef.isVertical : false
    readonly property bool isLeftBar: barRef ? barRef.isLeftBar : false

    signal closeFinished

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: !root.isBottom && !root.isVertical
    anchors.bottom: root.isBottom
    anchors.left: root.isVertical && root.isLeftBar
    anchors.right: root.isVertical && !root.isLeftBar
    margins.top: (!root.isBottom && !root.isVertical) ? ((root.barRef ? (root.barRef.clearanceBottomY !== undefined ? root.barRef.clearanceBottomY : root.barRef.barBottomY) : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd) : 0
    margins.bottom: root.isBottom ? ((root.barRef && root.barRef.screen ? (root.barRef.screen.height - (root.barRef.clearanceTopY !== undefined ? root.barRef.clearanceTopY : root.barRef.barTopY)) : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd) : 0
    margins.left: (root.isVertical && root.isLeftBar) ? ((root.barRef ? (root.barRef.clearanceDistanceX !== undefined ? root.barRef.clearanceDistanceX : (Theming.barHeight + Theming.barPadding)) : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd) : 0
    margins.right: (root.isVertical && !root.isLeftBar) ? ((root.barRef ? (root.barRef.clearanceDistanceX !== undefined ? root.barRef.clearanceDistanceX : (Theming.barHeight + Theming.barPadding)) : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd) : 0

    onVisibleChanged: if (!visible)
        closeFinished()

    Binding {
        target: root
        property: "screen"
        value: root.barRef ? root.barRef.screen : null
    }
}
