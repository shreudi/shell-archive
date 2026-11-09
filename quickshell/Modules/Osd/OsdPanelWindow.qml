import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Modules.Bar

// Shared PanelWindow shell for OSD overlays.
// Encapsulates the namespace, layer, keyboard focus, top anchor, and screen binding.
// Inner content (OsdProgress/OsdText) is provided by the caller.
PanelWindow {
    id: root

    property var barRef: null
    // Standalone OSD always sits on the top or bottom edge so the panel
    // clears the island/bar via the BarGeometry start/end positions + far edge, even with a
    // vertical bar. Island rest-state OSD is unaffected (DynamicIsland).
    // Vertical without a floating island: no bar thickness in Y, only the frame.
    // Bar edge as geometry Orientation/Edge; MatusConfig fallback covers the null-bar startup edge.
    readonly property int barOrientation: barRef && barRef.geometry ? barRef.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: barRef && barRef.geometry ? barRef.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool verticalOnlyFrame: root.barOrientation === BarGeometry.Orientation.Vertical && !(barRef && barRef.geometry && barRef.geometry.isDynamicIslandActive && !barRef.state.dynamicIslandEffectiveAutoHide)
    readonly property real frameClearance: barRef ? barRef.geometry.frameInset : (MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0)
    // Clearance Y: vertical uses island far edge alone (endPos is across-axis there); horizontal pushes endPos out to island far edge when pill hangs lower.
    readonly property real effectiveClearanceBottomY: root.verticalOnlyFrame ? root.frameClearance : (root.barRef ? (root.barRef.geometry.isVertical ? root.barRef.geometry.dynamicIslandFarEdge : (root.barRef.geometry.isDynamicIslandPill ? Math.max(root.barRef.geometry.endPos, root.barRef.geometry.dynamicIslandFarEdge) : root.barRef.geometry.endPos)) : (Theming.barHeight + Theming.barPadding))

    signal closeFinished

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.top: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End)
    anchors.bottom: root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End
    margins.top: (!(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End)) ? (root.effectiveClearanceBottomY + Theming.spacingMd) : 0
    margins.bottom: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? ((root.barRef && root.barRef.screen ? (root.barRef.screen.height - (root.barRef.geometry.isDynamicIslandPill ? Math.min(root.barRef.geometry.startPos, root.barRef.geometry.windowHeight - root.barRef.geometry.dynamicIslandFarEdge) : root.barRef.geometry.startPos)) : (Theming.barHeight + Theming.barPadding)) + Theming.spacingMd) : 0

    onVisibleChanged: if (!visible)
        closeFinished()

    Binding {
        target: root
        property: "screen"
        value: root.barRef ? root.barRef.screen : null
    }
}
