import QtQuick
import qs.Core

// Small circular dot separator for visual grouping in the bar.
Rectangle {
    // Pure separator — never draws background group chrome in any bar mode.
    readonly property bool noChrome: true

    readonly property real size: Math.round(6 * Theming.paddingMultiplier)

    width: size
    height: size
    radius: size / 2
    color: Theming.outlineVariant
}
