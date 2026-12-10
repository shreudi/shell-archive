pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows

// Per-widget context menu inside edit mode
Item {
    id: root

    readonly property string _targetId: MatusEditMode.widgetMenuTarget
    readonly property var _entry: _targetId !== "" ? MatusWidgetRegistry.get(_targetId) : null
    readonly property bool _shown: MatusEditMode.widgetMenuOpen && !MatusEditMode.widgetMenuConfigOpen
    readonly property var _anchor: {
        var r = MatusEditMode.widgetMenuRect
        if (!r || !parent)
            return null
        return EditModeLogic.anchorBeside(r, implicitWidth, implicitHeight, parent.width, parent.height, Theming.spacing)
    }

    implicitWidth: menuCard.width
    implicitHeight: menuCard.height
    width: root._shown ? implicitWidth : 0
    height: root._shown ? implicitHeight : 0
    opacity: root._shown ? 1.0 : 0.0
    visible: opacity > 0.001

    x: root._anchor ? root._anchor.x : 0
    y: root._anchor ? root._anchor.y : 0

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
                    title: root._entry ? root._entry.name : ""
                }
            }

            Column {
                width: parent.width
                spacing: Theming.spacingXs

                // Widget options
                MatusConnectedRow {
                    width: parent.width
                    first: true
                    iconName: "tune"
                    title: "Widget options"
                    enabled: root._entry !== null && root._entry.subPageIdx >= 0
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
                        var id = root._targetId
                        MatusEditMode.closeWidgetMenu()
                        MatusEditMode.removeWidget(id)
                    }
                }
            }
        }
    }
}
