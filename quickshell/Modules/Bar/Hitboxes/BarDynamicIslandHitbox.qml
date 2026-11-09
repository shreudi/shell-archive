pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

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
        readonly property real dynamicIslandAlongPos: root.geometry.orientation === 1 ? (root.geometry.isDynamicIslandNotch ? 0 : root.geometry.padStart) : ((root.geometry.windowWidth - dynamicIslandWidth) / 2)
        readonly property real dynamicIslandAcrossPos: root.geometry.orientation === 1 ? ((root.geometry.windowWidth - dynamicIslandWidth) / 2) : (root.geometry.edge === 0 ? (root.geometry.isDynamicIslandNotch ? 0 : (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((root.contentArea.height - (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight)) / 2))) : (root.geometry.windowHeight - dynamicIslandHeight - (root.geometry.isDynamicIslandNotch ? 0 : (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((root.contentArea.height - (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight)) / 2)))))
        readonly property var hitboxRect: root.geometry.project({
            alongPos: dynamicIslandAlongPos,
            acrossPos: dynamicIslandAcrossPos,
            alongSize: root.geometry.orientation === 1 ? dynamicIslandHeight : dynamicIslandWidth,
            acrossSize: root.geometry.orientation === 1 ? dynamicIslandWidth : dynamicIslandHeight
        })
        readonly property real alongOffset: root.geometry.orientation === 1 ? (root.state.orientationOffsetY + root.state.dynamicIslandRevealTranslateY) : root.state.orientationOffsetX
        readonly property real acrossOffset: root.geometry.orientation === 1 ? 0 : root.state.dynamicIslandRevealTranslateY
        readonly property var offsetDelta: root.geometry.offsetDelta(alongOffset, acrossOffset)

        visible: root.geometry.isDynamicIslandActive
        x: hitboxRect.x
        y: hitboxRect.y
        width: hitboxRect.width
        height: hitboxRect.height
        transform: Translate {
            x: dynamicIslandHitbox.offsetDelta.x
            y: dynamicIslandHitbox.offsetDelta.y
        }
    }
}
