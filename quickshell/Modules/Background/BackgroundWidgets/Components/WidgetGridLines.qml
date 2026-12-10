pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Alignment grid for manual widget positioning: GPU tile cell grid with
// accented major lines every 6 cells (144px widget base unit), intersection dots,
// and center crosshairs that illuminate when widget axes cross canvas center.
Item {
    id: root

    // --- Public API ---
    property int gridSize: 24
    property bool centerXActive: false
    property bool centerYActive: false
    property real reveal: 1.0
    property real revealBand: MatusMotion.editRevealBand

    // Tile grid shader — renders crisp tile borders, major 6-cell divisions, and intersection dots
    ShaderEffect {
        property real widthPx: root.width
        property real heightPx: root.height
        property real gridSize: root.gridSize
        property vector4d lineCol: Qt.vector4d(Theming.outlineVariant.r, Theming.outlineVariant.g, Theming.outlineVariant.b, 0.25)
        property vector4d dotCol: Qt.vector4d(Theming.primary.r, Theming.primary.g, Theming.primary.b, 0.70)
        property vector4d majorCol: Qt.vector4d(Theming.primary.r, Theming.primary.g, Theming.primary.b, 0.45)
        property real reveal: root.reveal
        property real revealBand: root.revealBand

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
        color: root.centerXActive ? Theming.primary : Theming.withAlpha(Theming.primary, 0.30)
        opacity: (root.centerXActive ? 1.0 : 0.5) * root.reveal

        Behavior on color {
            ColorAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }
    }

    // Horizontal center alignment guide
    Rectangle {
        id: centerLineH

        y: Math.round(root.height / 2 - height / 2)
        width: root.width
        height: root.centerYActive ? 2 : 1
        color: root.centerYActive ? Theming.primary : Theming.withAlpha(Theming.primary, 0.30)
        opacity: (root.centerYActive ? 1.0 : 0.5) * root.reveal

        Behavior on color {
            ColorAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }
    }

    // Center crosshair intersection badge
    Rectangle {
        x: Math.round(root.width / 2 - width / 2)
        y: Math.round(root.height / 2 - height / 2)
        width: Math.round(8 * Theming.paddingMultiplier)
        height: width
        radius: width / 2
        color: (root.centerXActive && root.centerYActive) ? Theming.primary : Theming.withAlpha(Theming.primary, 0.40)
        opacity: root.reveal
        border.width: 1
        border.color: Theming.primary

        Behavior on color {
            ColorAnimation {
                duration: MatusMotion.durationFastEffects
            }
        }
    }
}
