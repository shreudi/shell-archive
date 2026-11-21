pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Hub

Rectangle {
    id: root

    // --- Public API ---
    required property HubState hubState

    // --- Local State ---
    // User tile first, then regular tabs — all through one unified button.
    readonly property list<var> navItems: [PageRegistry.pages[PageRegistry.userPageIdx], ...PageRegistry.pages.filter(page => !page.userOnly)]

    // --- Bindings ---
    implicitWidth: 260
    Layout.fillHeight: true
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

    // Window drag handle (entire sidebar body). A Flickable accepts all
    // left-button presses, so a MouseArea below it never fires — DragHandler
    // only activates past the drag threshold and can take over from items.
    // Vertical drags stay reserved for scrolling the nav list.
    DragHandler {
        target: null
        yAxis.enabled: false
        grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType
        onActiveChanged: {
            if (active && root.QsWindow.window)
                root.QsWindow.window.startSystemMove()
        }
    }

    // Scrollable nav list: user tile + tab buttons in a single Repeater
    Flickable {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        contentHeight: buttonCol.implicitHeight
        clip: true

        ColumnLayout {
            id: buttonCol

            anchors.fill: parent
            spacing: Theming.spacingLg

            Repeater {
                model: root.navItems

                HubTabButton {
                    required property int index
                    required property var modelData

                    // Registry index for tabs; the user tile sits above the tab list.
                    readonly property int pageIdx: modelData.userOnly ? PageRegistry.userPageIdx : index - 1

                    showAvatar: modelData.userOnly === true
                    iconName: modelData.icon
                    title: modelData.title
                    subtitle: modelData.subtitle
                    active: root.hubState.currentPageIdx === pageIdx
                    enabled: !modelData.wip
                    opacity: enabled ? 1 : Theming.opacityDisabled

                    onClicked: root.hubState.currentPageIdx = pageIdx
                }
            }
        }
    }
}
