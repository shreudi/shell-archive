pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Background grid lines and center alignment guides shown during widget drag / edit mode.
Item {
    id: root

    // --- Public API ---
    readonly property int gridSize: 24
    property bool centerXActive: false
    property bool centerYActive: false

    // Vertical grid lines
    Repeater {
        model: Math.ceil(root.width / root.gridSize)

        Rectangle {
            required property int index

            x: index * root.gridSize
            width: 1
            height: root.height
            color: Theming.withAlpha(Theming.outlineVariant, 0.2)
        }
    }

    // Horizontal grid lines
    Repeater {
        model: Math.ceil(root.height / root.gridSize)

        Rectangle {
            required property int index

            y: index * root.gridSize
            width: root.width
            height: 1
            color: Theming.withAlpha(Theming.outlineVariant, 0.2)
        }
    }

    // Vertical center alignment guide
    Rectangle {
        id: centerLineV

        x: Math.round(root.width / 2 - width / 2)
        width: root.centerXActive ? 2 : 1
        height: root.height
        color: root.centerXActive ? Theming.primary : Theming.withAlpha(Theming.primary, 0.4)
        opacity: root.centerXActive ? 1.0 : 0.6

        Behavior on color {
            ColorAnimation {
                duration: MatusMotion.durationFastSpatial
            }
        }
    }

    // Horizontal center alignment guide
    Rectangle {
        id: centerLineH

        y: Math.round(root.height / 2 - height / 2)
        width: root.width
        height: root.centerYActive ? 2 : 1
        color: root.centerYActive ? Theming.primary : Theming.withAlpha(Theming.primary, 0.4)
        opacity: root.centerYActive ? 1.0 : 0.6

        Behavior on color {
            ColorAnimation {
                duration: MatusMotion.durationFastSpatial
            }
        }
    }
}
