pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Dynamic-island input mask: the island-rect twin of the visual island, so
// the mask rect equals the island rect by construction in every orientation.
// Projected in along/across space: vertical islands anchor top-center,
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

    property alias islandHitbox: dynamicIslandHitbox
    property alias outsideCatcher: islandOutsideClickCatcher
    readonly property var islandRect: dynamicIslandHitbox.islandRect
    readonly property var offsetDelta: dynamicIslandHitbox.offsetDelta

    anchors.fill: parent

    // Fullscreen click-outside catcher for Dynamic Island
    MouseArea {
        id: islandOutsideClickCatcher

        anchors.fill: parent
        visible: root.geometry.isIslandActive && root.expanded
        z: 1
        onClicked: {
            if (root.dynamicIsland)
                root.dynamicIsland.close()
        }
    }

    Item {
        id: dynamicIslandHitbox

        readonly property real islandWidth: root.dynamicIsland ? (root.dynamicIsland.width > 0 ? root.dynamicIsland.width : root.dynamicIsland.currentWidth) : 0
        readonly property real islandHeight: root.dynamicIsland ? (root.dynamicIsland.height > 0 ? root.dynamicIsland.height : root.dynamicIsland.currentHeight) : 0
        readonly property real islandAlongPos: root.geometry.orientation === 1 ? (root.geometry.isIslandNotch ? 0 : root.geometry.padStart) : ((root.geometry.windowWidth - islandWidth) / 2)
        readonly property real islandAcrossPos: root.geometry.orientation === 1 ? ((root.geometry.windowWidth - islandWidth) / 2) : (root.geometry.edge === 0 ? (root.geometry.isIslandNotch ? 0 : (root.geometry.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((root.contentArea.height - (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight)) / 2))) : (root.geometry.windowHeight - islandHeight - (root.geometry.isIslandNotch ? 0 : (root.geometry.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((root.contentArea.height - (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight)) / 2)))))
        readonly property var islandRect: root.geometry.project({
            alongPos: islandAlongPos,
            acrossPos: islandAcrossPos,
            alongSize: root.geometry.orientation === 1 ? islandHeight : islandWidth,
            acrossSize: root.geometry.orientation === 1 ? islandWidth : islandHeight
        })
        readonly property real alongOffset: root.geometry.orientation === 1 ? (root.state.orientationOffsetY + root.state.islandRevealTranslateY) : root.state.orientationOffsetX
        readonly property real acrossOffset: root.geometry.orientation === 1 ? 0 : root.state.islandRevealTranslateY
        readonly property var offsetDelta: root.geometry.offsetDelta(alongOffset, acrossOffset)

        visible: root.geometry.isIslandActive
        x: islandRect.x
        y: islandRect.y
        width: islandRect.width
        height: islandRect.height
        transform: Translate {
            x: dynamicIslandHitbox.offsetDelta.x
            y: dynamicIslandHitbox.offsetDelta.y
        }
    }
}
