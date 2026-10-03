pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Nebula WidgetScreen-style arrange grid: GPU dot grid with brighter major
// guide lines every 5 cells, plus center guides that solidify when a dragged
// widget's center crosses the canvas center. Hosted only while dragging.
Item {
    id: root

    // --- Public API ---
    property int gridSize: 24
    property bool centerXActive: false
    property bool centerYActive: false

    // Dot + major-guide grid — shader, not Canvas (screen-wide 2D Canvas is
    // banned, performance §11); cell size and colors arrive as uniforms
    ShaderEffect {
        property real widthPx: root.width
        property real heightPx: root.height
        property real gridSize: root.gridSize
        property vector4d lineCol: Qt.vector4d(Theming.outlineVariant.r, Theming.outlineVariant.g, Theming.outlineVariant.b, 0.25)
        property vector4d dotCol: Qt.vector4d(Theming.primary.r, Theming.primary.g, Theming.primary.b, 0.55)

        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("../../../../Shaders/qsb/grid.frag.qsb")
        blending: true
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
