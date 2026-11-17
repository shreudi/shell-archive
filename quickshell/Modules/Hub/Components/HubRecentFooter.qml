pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual
import qs.Modules.Hub

// HubRecentFooter — Undo strip at the bottom of the Home view.
// Shows up to 3 recently modified settings with one-click undo restoration.
RowLayout {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Bindings ---
    implicitHeight: Math.round(36 * Theming.spacingMultiplier)
    spacing: Math.round(10 * Theming.spacingMultiplier)

    // --- Child Objects ---
    MatusText {
        Layout.alignment: Qt.AlignVCenter
        text: "Recently changed"
        color: Theming.surfaceVariantOn
        size: Math.round(14 * Theming.fontMultiplier)
        weight: MatusText.Weight.Medium
    }

    // Empty state placeholder
    MatusText {
        Layout.alignment: Qt.AlignVCenter
        visible: root.hubState.recentChanges.length === 0
        text: "Nothing yet, what you change shows up here to undo"
        color: Theming.surfaceVariantOn
        opacity: 0.6
        size: Math.round(14 * Theming.fontMultiplier)
    }

    // Recent change undo pills
    Repeater {
        model: root.hubState.recentChanges.slice(-3).reverse()

        delegate: Rectangle {
            id: undoPill

            required property var modelData

            Layout.alignment: Qt.AlignVCenter
            implicitHeight: Math.round(36 * Theming.paddingMultiplier)
            implicitWidth: pillContent.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: pillArea.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.08) : Theming.surfaceContainerHigh
            border.width: 1
            border.color: Theming.withAlpha(Theming.surfaceVariantOn, 0.25)

            RowLayout {
                id: pillContent

                anchors.centerIn: parent
                spacing: Math.round(8 * Theming.spacingMultiplier)

                MatusIcon {
                    text: "undo"
                    font.pixelSize: Math.round(16 * Theming.fontMultiplier)
                    color: Theming.surfaceVariantOn
                }

                MatusText {
                    text: undoPill.modelData.label ?? ""
                    color: Theming.surfaceVariantOn
                    size: Math.round(14 * Theming.fontMultiplier)
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: pillArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.hubState.undoChange(undoPill.modelData.id)
            }
        }
    }

    // Spacer to absorb right-hand whitespace
    Item {
        Layout.fillWidth: true
    }
}
