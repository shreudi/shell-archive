pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Popout.Dashboard.Music

// Full Music dashboard view:
// combines Hero album art + vinyl presentation and M3 Wave controls deck on the left,
// paired with a multi-mode Stage card (synced lyrics, audio visualiser, track specs) on the right.
// Publishes its own footprint so DashboardContent morphs around it.
RowLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    property int activeStageTab: 0

    readonly property var player: MatusMprisService.activePlayer

    // --- Layout & Geometry ---
    readonly property int leftColWidth: Math.round(420 * Theming.paddingMultiplier)

    readonly property int rightColWidth: Math.round(410 * Theming.paddingMultiplier)

    readonly property int topRowHeight: Math.round(170 * Theming.paddingMultiplier)

    readonly property int bottomRowHeight: Math.round(200 * Theming.paddingMultiplier)

    readonly property int totalHeight: topRowHeight + Theming.spacingMd + bottomRowHeight

    // --- Signals ---
    // Bubble-up from the hero "Listening from" link so the popout can close
    signal focusRequested

    implicitWidth: leftColWidth + Theming.spacingMd + rightColWidth
    implicitHeight: totalHeight
    spacing: Theming.spacingMd

    // Left Column: Hero Art + Controls Deck
    ColumnLayout {
        Layout.preferredWidth: root.leftColWidth
        Layout.preferredHeight: root.totalHeight
        Layout.fillHeight: true
        spacing: Theming.spacingMd

        // Top: Hero Artwork Card
        MusicHeroArtwork {
            Layout.fillWidth: true
            Layout.preferredHeight: root.topRowHeight
            isOpen: root.isOpen
            player: root.player
            onFocusRequested: root.focusRequested()
        }

        // Bottom: Controls Deck Card
        MusicControlsDeck {
            Layout.fillWidth: true
            Layout.preferredHeight: root.bottomRowHeight
            isOpen: root.isOpen
            player: root.player
            lyricsActive: root.activeStageTab === 1
            onLyricsToggled: root.activeStageTab = root.activeStageTab === 1 ? 0 : 1
        }
    }

    // Right Column: Full-Height Showcase Stage
    MusicStageCard {
        Layout.preferredWidth: root.rightColWidth
        Layout.preferredHeight: root.totalHeight
        Layout.fillHeight: true
        isOpen: root.isOpen
        player: root.player
        activeTab: root.activeStageTab
        onTabSelected: tab => root.activeStageTab = tab
    }
}
