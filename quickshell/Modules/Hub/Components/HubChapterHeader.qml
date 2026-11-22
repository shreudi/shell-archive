pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubChapterHeader — Navigation header for the opened Chapter view.
// Contains the back button (returns to Overview or Home) and right action buttons (Search, Grid view).
RowLayout {
    id: root

    required property HubState hubState

    // Reach the enclosing Hub window for system window move dragging
    readonly property var hubWindow: QsWindow.window

    implicitHeight: Math.round(56 * Theming.paddingMultiplier)
    spacing: Math.round(12 * Theming.spacingMultiplier)

    // Left: Circular Back Button
    MatusIconButton {
        id: backBtn

        Layout.alignment: Qt.AlignVCenter
        iconName: "arrow_back"
        buttonSize: Math.round(56 * Theming.paddingMultiplier)
        iconSize: Math.round(24 * Theming.fontMultiplier)
        bgColor: Theming.surfaceContainerHigh
        hoverColor: Theming.surfaceContainerHighest
        iconColor: Theming.surfaceOn
        restShape: MaterialShape.Shape.Circle
        morphShape: MaterialShape.Shape.Circle
        engage: MatusIconButton.Engage.Morph
        onClicked: {
            if (root.hubState.subPageIdxStack.length > 1) {
                root.hubState.closeSubPage()
            } else if (root.hubState.currentSubPageIdx !== -1 || root.hubState.subPageIdxStack.length > 0) {
                root.hubState.openChapter(root.hubState.currentChapterIdx, -1)
            } else {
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
        MatusIconButton {
            id: searchBtn

            Layout.alignment: Qt.AlignVCenter
            iconName: "search"
            buttonSize: Math.round(56 * Theming.paddingMultiplier)
            iconSize: Math.round(24 * Theming.fontMultiplier)
            bgColor: Theming.surfaceContainerHigh
            hoverColor: Theming.surfaceContainerHighest
            iconColor: Theming.surfaceOn
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.Circle
            engage: MatusIconButton.Engage.Morph
            onClicked: root.hubState.openSearch()
        }

        // Grid view / Home button
        MatusIconButton {
            id: gridBtn

            Layout.alignment: Qt.AlignVCenter
            iconName: "grid_view"
            buttonSize: Math.round(56 * Theming.paddingMultiplier)
            iconSize: Math.round(24 * Theming.fontMultiplier)
            bgColor: Theming.surfaceContainerHigh
            hoverColor: Theming.surfaceContainerHighest
            iconColor: Theming.surfaceOn
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.Circle
            engage: MatusIconButton.Engage.Morph
            onClicked: root.hubState.openHome()
        }
    }
}
