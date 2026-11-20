pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Hub

// HubChapterView — Complete Two-Column Chapter surface.
// Coordinates top navigation header, left hero sidebar, and right content host.
ColumnLayout {
    id: root

    // --- Public API ---
    required property HubState hubState
    readonly property alias currentItem: chapterContent.currentItem

    // --- Local State ---
    readonly property var ch: HubChapters.chapters[root.hubState.currentChapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(root.hubState.currentChapterIdx)

    // --- Bindings ---
    spacing: Math.round(16 * Theming.spacingMultiplier)

    // --- Child Objects ---
    HubChapterHeader {
        Layout.fillWidth: true
        hubState: root.hubState
    }

    Rectangle {
        id: chapterCard

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(36 * Theming.radiusMultiplier)
        color: root.tone.bg
        clip: true

        // Base hover sink keeps delivery agent's hoveredLeafItemFound true (see gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(36 * Theming.spacingMultiplier)
            anchors.rightMargin: Math.round(24 * Theming.spacingMultiplier)
            anchors.topMargin: Math.round(32 * Theming.spacingMultiplier)
            anchors.bottomMargin: Math.round(24 * Theming.spacingMultiplier)
            spacing: Math.round(28 * Theming.spacingMultiplier)

            HubChapterSidebar {
                Layout.preferredWidth: Math.round(280 * Theming.spacingMultiplier)
                Layout.maximumWidth: Math.round(280 * Theming.spacingMultiplier)
                Layout.minimumWidth: Math.round(280 * Theming.spacingMultiplier)
                Layout.fillWidth: false
                Layout.fillHeight: true
                chapterIdx: root.hubState.currentChapterIdx
                hubState: root.hubState
            }

            HubChapterContent {
                id: chapterContent

                Layout.fillWidth: true
                Layout.fillHeight: true
                hubState: root.hubState
            }
        }
    }
}
