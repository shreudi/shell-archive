import QtQuick
import qs.Core

// Thin vertical line separator for visual grouping in the bar.
Rectangle {
    // Pure separator — never draws background group chrome in any bar mode.
    readonly property bool noChrome: true

    width: 1
    height: Math.round(0.6 * Theming.barHeight)
    color: Theming.outlineVariant
}
