pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Hub

// HubChapterHeader — Navigation header for the opened Chapter view.
// Contains the back button (returns to Overview or Home) and right action buttons (Search, Grid view).
RowLayout {
    id: root

    // --- Public API ---
    required property HubState hubState

    // Reach the enclosing Hub window for system window move dragging
    readonly property var hubWindow: QsWindow.window

    // --- Bindings ---
    implicitHeight: Math.round(56 * Theming.paddingMultiplier)
    spacing: Math.round(12 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Left: Circular Back Button
    Rectangle {
        id: backBtn

        Layout.alignment: Qt.AlignVCenter
        implicitWidth: Math.round(56 * Theming.paddingMultiplier)
        implicitHeight: implicitWidth
        radius: implicitWidth / 2
        color: backArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh

        MatusIcon {
            anchors.centerIn: parent
            text: "arrow_back"
            font.pixelSize: Math.round(24 * Theming.fontMultiplier)
            color: Theming.surfaceOn
        }

        MouseArea {
            id: backArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.hubState.currentSubPageIdx !== -1 || root.hubState.subPageIdxStack.length > 0)
                    root.hubState.openChapter(root.hubState.currentChapterIdx, -1)
                else
                    root.hubState.openHome()
            }
        }
    }

    // Center draggable titlebar drag spacer
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: Math.round(56 * Theming.paddingMultiplier)

        DragHandler {
            target: null
            grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType
            onActiveChanged: {
                if (active && root.hubWindow)
                    root.hubWindow.startSystemMove()
            }
        }
    }

    // Right Action Buttons
    RowLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: Math.round(10 * Theming.spacingMultiplier)

        // Search button
        Rectangle {
            id: searchBtn

            implicitWidth: Math.round(56 * Theming.paddingMultiplier)
            implicitHeight: implicitWidth
            radius: Math.round(18 * Theming.radiusMultiplier)
            color: searchArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh

            MatusIcon {
                anchors.centerIn: parent
                text: "search"
                font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                color: Theming.surfaceOn
            }

            MouseArea {
                id: searchArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.hubState.openSearch()
            }
        }

        // Grid view / Home button
        Rectangle {
            id: gridBtn

            implicitWidth: Math.round(56 * Theming.paddingMultiplier)
            implicitHeight: implicitWidth
            radius: Math.round(18 * Theming.radiusMultiplier)
            color: gridArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh

            MatusIcon {
                anchors.centerIn: parent
                text: "grid_view"
                font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                color: Theming.surfaceOn
            }

            MouseArea {
                id: gridArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.hubState.openHome()
            }
        }
    }
}
