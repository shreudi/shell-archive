import QtQuick
import qs.Core

// Thin vertical line separator for visual grouping in the bar.
Rectangle {
    // No standalone pill in pills mode; joins the fused run in segmented mode.
    readonly property bool selfChrome: true

    width: 1
    height: Math.round(0.6 * Theming.barHeight)
    color: Theming.outlineVariant
}
