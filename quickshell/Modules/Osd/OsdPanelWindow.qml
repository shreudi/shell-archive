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
    // Standalone OSD always sits on the top or bottom edge so the panel
    // clears the island/bar via the BarContent clearance edges, even with a
    // vertical bar. Island rest-state OSD is unaffected (DynamicIsland).
    // Vertical without a floating island: no bar thickness in Y, only the frame.
    readonly property bool isBottom: barRef ? barRef.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool isVertical: barRef ? barRef.isVertical : (MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right")
    readonly property bool isIslandPill: barRef ? (barRef.isIslandPill !== undefined ? barRef.isIslandPill : false) : false
    readonly property bool verticalOnlyFrame: root.isVertical && !root.isIslandPill
    readonly property real frameClearance: barRef ? (barRef.frameInset !== undefined ? barRef.frameInset : 0) : (MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0)
    readonly property real effectiveClearanceBottomY: root.verticalOnlyFrame ? root.frameClearance : (root.barRef ? (root.barRef.clearanceBottomY !== undefined ? root.barRef.clearanceBottomY : root.barRef.barBottomY) : (Theming.barHeight + Theming.barPadding))

    signal closeFinished

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: !root.isBottom
    anchors.bottom: root.isBottom
    margins.top: (!root.isBottom) ? (root.effectiveClearanceBottomY + Theming.spacingMd) : 0
    margins.bottom: root.isBottom ? ((root.barRef && root.barRef.screen ? (root.barRef.screen.height - (root.barRef.clearanceTopY !== undefined ? root.barRef.clearanceTopY : root.barRef.barTopY)) : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd) : 0

    onVisibleChanged: if (!visible)
        closeFinished()

    Binding {
        target: root
        property: "screen"
        value: root.barRef ? root.barRef.screen : null
    }
}
