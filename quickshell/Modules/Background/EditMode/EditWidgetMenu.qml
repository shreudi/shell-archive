pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components

// Per-widget context menu inside edit mode: options panel and remove —
// built from the Hub connected-row family. Mutually exclusive with
// EditWidgetConfigPanel and anchored beside the target widget.
Item {
    id: root

    readonly property string targetId: MatusEditMode.widgetMenuTarget
    readonly property var entry: targetId !== "" ? MatusWidgetRegistry.get(targetId) : null
    readonly property bool shown: MatusEditMode.widgetMenuOpen && !MatusEditMode.widgetMenuConfigOpen
    // Red accent tone for the destructive row (standard row background)
    readonly property var destructiveTone: ({
            row: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency),
            on: Theming.error,
            acc: Theming.error,
            accOn: Theming.error,
            bg: Theming.withAlpha(Theming.error, 0.15)
        })
    // Beside the widget: right if it sits left of the screen center, else left
    readonly property var anchor: {
        var r = MatusEditMode.widgetMenuRect
        if (!r || !parent)
            return null
        return EditModeLogic.anchorBeside(r, implicitWidth, implicitHeight, parent.width, parent.height)
    }

    implicitWidth: menuCard.width
    implicitHeight: menuCard.height
    // Zero geometry while hidden so the chrome window mask contributes nothing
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
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Widget identity header
            Item {
                width: parent.width
                height: Math.round(26 * Theming.paddingMultiplier)

                MatusRowLayout {
                    anchors.fill: parent
                    showIconCircle: false
                    iconName: root.entry ? root.entry.icon : ""
                    title: root.entry ? root.entry.name : ""
                }
            }

            // Widget options
            HubNavRow {
                width: parent.width
                first: true
                iconName: "tune"
                title: "Widget options"
                enabled: root.entry !== null && root.entry.subPageIdx >= 0
                opacity: enabled ? 1.0 : Theming.opacityHint
                onClicked: MatusEditMode.widgetMenuConfigOpen = true
            }

            // Remove from desktop
            MatusConnectedRow {
                width: parent.width
                last: true
                tone: root.destructiveTone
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
