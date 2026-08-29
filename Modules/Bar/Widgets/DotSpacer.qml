import QtQuick
import qs.Core

// Small circular dot separator for visual grouping in the bar.
Rectangle {
    readonly property real size: Math.round(6 * Theming.paddingMultiplier)

    width: size
    height: size
    radius: size / 2
    color: Theming.outlineVariant
}
