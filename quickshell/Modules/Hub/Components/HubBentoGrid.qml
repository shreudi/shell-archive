pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Core
import qs.Components.Visual
import qs.Modules.Hub

// HubBentoGrid — 3-column scrollable grid layout for all 12 Garden Chapters.
// Provides responsive column width calculation (3 per row) and uniform tile heights.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Local State ---
    readonly property real gridGap: Math.round(12 * Theming.spacingMultiplier)
    readonly property real colWidth: Math.max(120, Math.floor((width - 2 * root.gridGap) / 3))
    readonly property real tileHeight: Math.max(140, Math.round(155 * Theming.paddingMultiplier))

    // --- Child Objects ---
    Flickable {
        id: gridFlickable

        anchors.fill: parent
        contentWidth: width
        contentHeight: grid.implicitHeight + Math.round(12 * Theming.paddingMultiplier)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Base hover sink keeps delivery agent's hoveredLeafItemFound true (see gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        ScrollBar.vertical: MatusScrollBar {
            flickable: gridFlickable
        }

        Grid {
            id: grid

            width: parent.width
            columns: 3
            columnSpacing: root.gridGap
            rowSpacing: root.gridGap

            Repeater {
                model: HubChapters.chapters.length

                delegate: HubBentoTile {
                    required property int index

                    width: root.colWidth
                    height: root.tileHeight
                    chapterIdx: index
                    hubState: root.hubState
                    isBig: false
                }
            }
        }
    }
}
