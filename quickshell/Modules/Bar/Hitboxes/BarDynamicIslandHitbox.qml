pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Bar

// Dynamic-island input mask: the Dynamic Island rect twin of the visual island, so
// the mask rect equals the Dynamic Island rect by construction in every orientation.
// Projected in along/across space: vertical Dynamic Islands anchor top-center,
// horizontal ones center on the bar row. Also owns the expanded click-outside
// catcher consumed by ShellMask.
Item {
    id: root

    // --- Public API ---
    property var geometry: null
    property var state: null
    property var contentArea: null
    property var dynamicIsland: null
    property bool expanded: false

    property alias hitbox: dynamicIslandHitbox
    property alias outsideCatcher: islandOutsideClickCatcher
    readonly property var hitboxRect: dynamicIslandHitbox.hitboxRect
    readonly property var offsetDelta: dynamicIslandHitbox.offsetDelta

    // Mask items consumed by ShellMask: null while inactive, so the
    // active-time predicates live here beside the state they read.
    readonly property Item hitboxMaskItem: root.geometry.isDynamicIslandActive && (!(root.geometry.isVertical ? root.state.dynamicIslandEffectiveAutoHide : root.state.effectiveAutoHide) || (root.geometry.isVertical ? root.state.dynamicIslandReveal : root.state.barReveal)) ? dynamicIslandHitbox : null
    readonly property Item outsideCatcherMaskItem: root.geometry.isDynamicIslandActive && root.expanded ? islandOutsideClickCatcher : null

    anchors.fill: parent

    // Fullscreen click-outside catcher for Dynamic Island
    MouseArea {
        id: islandOutsideClickCatcher

        anchors.fill: parent
        visible: root.geometry.isDynamicIslandActive && root.expanded
        z: 1
        onClicked: {
            if (root.dynamicIsland)
                root.dynamicIsland.close()
        }
    }

    Item {
        id: dynamicIslandHitbox

        readonly property real dynamicIslandWidth: root.dynamicIsland ? (root.dynamicIsland.width > 0 ? root.dynamicIsland.width : root.dynamicIsland.currentWidth) : 0
        readonly property real dynamicIslandHeight: root.dynamicIsland ? (root.dynamicIsland.height > 0 ? root.dynamicIsland.height : root.dynamicIsland.currentHeight) : 0
        readonly property real dynamicIslandAlongPos: root.geometry.isVertical ? (root.geometry.isDynamicIslandNotch ? 0 : root.geometry.padAlong) : ((root.geometry.windowWidth - dynamicIslandWidth) / 2)
        readonly property real dynamicIslandAcrossPos: root.geometry.isVertical ? ((root.geometry.windowWidth - dynamicIslandWidth) / 2) : (root.geometry.edge === BarGeometry.Edge.Start ? (root.geometry.isDynamicIslandNotch ? 0 : (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((root.contentArea.height - (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight)) / 2))) : (root.geometry.windowHeight - dynamicIslandHeight - (root.geometry.isDynamicIslandNotch ? 0 : (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((root.contentArea.height - (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight)) / 2)))))
        readonly property var hitboxRect: root.geometry.project({
            alongPos: dynamicIslandAlongPos,
            acrossPos: dynamicIslandAcrossPos,
            alongSize: root.geometry.isVertical ? dynamicIslandHeight : dynamicIslandWidth,
            acrossSize: root.geometry.isVertical ? dynamicIslandWidth : dynamicIslandHeight
        })
        readonly property real alongOffset: root.geometry.isVertical ? (root.state.alongOffset + root.state.dynamicIslandRevealTranslateY) : root.state.alongOffset
        readonly property real acrossOffset: root.geometry.isVertical ? 0 : root.state.dynamicIslandRevealTranslateY
        readonly property var offsetDelta: root.geometry.offsetDelta(alongOffset, acrossOffset)

        visible: root.geometry.isDynamicIslandActive
        // Reveal offset baked into x/y, NOT transform: Translate — Quickshell's mask
        // Region only tracks item x/y/w/h, so a transform move never rebuilds the
        // input region (revealed island stays unclickable until another region flips).
        x: hitboxRect.x + offsetDelta.x
        y: hitboxRect.y + offsetDelta.y
        width: hitboxRect.width
        height: hitboxRect.height
    }
}
