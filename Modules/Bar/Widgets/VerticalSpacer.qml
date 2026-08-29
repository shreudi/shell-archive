import QtQuick
import qs.Core

// Thin vertical line separator for visual grouping in the bar.
Rectangle {
    width: 1
    height: Math.round(0.6 * Theming.barHeight)
    color: Theming.outlineVariant
}
