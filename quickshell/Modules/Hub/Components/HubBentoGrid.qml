pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

// HubBentoGrid — 4-column x 3-row asymmetric bento grid layout for the 6 Garden Chapters.
// Calculates column/row tracks and gap spanning math matching KiiteShell's view.rs.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Local State ---
    readonly property real gridGap: Math.round(12 * Theming.spacingMultiplier)
    readonly property real colWidth: Math.max(120, (width - 3 * gridGap) / 4)
    readonly property real rowHeight: Math.max(110, (height - 2 * gridGap) / 3)

    function span(n: real, track: real): real {
        return n * track + (n - 1) * root.gridGap
    }

    // --- Child Objects ---
    Column {
        anchors.fill: parent
        spacing: root.gridGap

        // Top Block (spans 2 rows)
        Row {
            width: parent.width
            height: root.span(2, root.rowHeight)
            spacing: root.gridGap

            // 01 Style & Theming (2 cols x 2 rows)
            HubBentoTile {
                width: root.span(2, root.colWidth)
                height: root.span(2, root.rowHeight)
                chapterIdx: 0
                hubState: root.hubState
                isBig: true
            }

            // 02 Background Widgets (1 col x 2 rows)
            HubBentoTile {
                width: root.colWidth
                height: root.span(2, root.rowHeight)
                chapterIdx: 1
                hubState: root.hubState
                isBig: false
            }

            // Right Column: 03 Status Bar (top) + 04 Dock & Launcher (bottom) (each 1 col x 1 row)
            Column {
                width: root.colWidth
                height: root.span(2, root.rowHeight)
                spacing: root.gridGap

                HubBentoTile {
                    width: root.colWidth
                    height: root.rowHeight
                    chapterIdx: 2
                    hubState: root.hubState
                    isBig: false
                }

                HubBentoTile {
                    width: root.colWidth
                    height: root.rowHeight
                    chapterIdx: 3
                    hubState: root.hubState
                    isBig: false
                }
            }
        }

        // Bottom Block (spans 1 row)
        Row {
            width: parent.width
            height: root.rowHeight
            spacing: root.gridGap

            // 05 Lockscreen (2 cols x 1 row)
            HubBentoTile {
                width: root.span(2, root.colWidth)
                height: root.rowHeight
                chapterIdx: 4
                hubState: root.hubState
                isBig: false
            }

            // 06 Services (2 cols x 1 row)
            HubBentoTile {
                width: root.span(2, root.colWidth)
                height: root.rowHeight
                chapterIdx: 5
                hubState: root.hubState
                isBig: false
            }
        }
    }
}
