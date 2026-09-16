import QtQuick
import qs.Core

// Thin visual divider line. Uses outlineVariant at 1px.
// Set orientation: Qt.Vertical for a column divider (1px wide, fills height).
Rectangle {
    property int orientation: Qt.Horizontal

    width: orientation === Qt.Vertical ? 1 : parent.width
    height: orientation === Qt.Vertical ? parent.height : 1
    color: Theming.withAlpha(Theming.outlineVariant, Theming.opacityHint)
}
