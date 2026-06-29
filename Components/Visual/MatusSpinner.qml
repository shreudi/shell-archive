import qs.Core
import QtQuick

// Rotating "sync" icon spinner for loading/scanning states.
// Override color, font.pixelSize, opacity, Layout props as needed.
Text {
    id: root

    property bool running: true
    property int speed: 1500

    text: "sync"
    color: Theming.surfaceVariantOn
    font.family: Theming.fontFamilyIcon
    font.pixelSize: Theming.iconSize

    RotationAnimator on rotation {
        running: root.running
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: root.speed
    }
}
