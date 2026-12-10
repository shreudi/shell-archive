pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Modules.Hub.Components

// Per-widget context menu inside edit mode
Item {
    id: root

    readonly property string targetId: MatusEditMode.widgetMenuTarget
    readonly property var entry: targetId !== "" ? MatusWidgetRegistry.get(targetId) : null
    readonly property bool shown: MatusEditMode.widgetMenuOpen && !MatusEditMode.widgetMenuConfigOpen
    readonly property var anchor: {
        var r = MatusEditMode.widgetMenuRect
        if (!r || !parent)
            return null
        return EditModeLogic.anchorBeside(r, implicitWidth, implicitHeight, parent.width, parent.height)
    }

    implicitWidth: menuCard.width
    implicitHeight: menuCard.height
    width: root.shown ? implicitWidth : 0
    height: root.shown ? implicitHeight : 0
    opacity: root.shown ? 1.0 : 0.0
    visible: opacity > 0.001

    x: root.anchor ? root.anchor.x : 0
    y: root.anchor ? root.anchor.y : 0
    transformOrigin: Item.Top

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Rectangle {
        id: menuCard

        width: Math.round(280 * Theming.paddingMultiplier)
        height: menuColumn.height + 2 * Math.round(8 * Theming.paddingMultiplier)
        radius: Theming.radiusLg
        color: Theming.shellSurface

        Column {
            id: menuColumn

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
            spacing: Theming.spacingSm

            // Widget identity header
            Item {
                width: parent.width
                height: Math.round(26 * Theming.paddingMultiplier)

                MatusRowLayout {
                    anchors.fill: parent
                    showIconCircle: false
                    title: root.entry ? root.entry.name : ""
                }
            }

            Column {
                width: parent.width
                spacing: Theming.spacingXs

                // Widget options
                HubNavRow {
                    width: parent.width
                    first: true
                    iconName: "tune"
                    title: "Widget options"
                    enabled: root.entry !== null && root.entry.subPageIdx >= 0
                    opacity: enabled ? 1.0 : Theming.opacityHint
                    color: Theming.surfaceContainer
                    onClicked: MatusEditMode.widgetMenuConfigOpen = true
                }

                // Remove from desktop
                MatusConnectedRow {
                    width: parent.width
                    last: true
                    active: true
                    iconName: "delete"
                    title: "Remove from desktop"
                    onClicked: {
                        var id = root.targetId
                        MatusEditMode.closeWidgetMenu()
                        MatusEditMode.removeWidget(id)
                    }
                }
            }
        }
    }
}
