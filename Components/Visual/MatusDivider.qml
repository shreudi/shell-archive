import QtQuick
import qs.Core

// Thin visual divider line. Uses outlineVariant at 1px.
// Override width/visible as needed for special cases.
Rectangle {
    width: parent.width
    height: 1
    color: Theming.withAlpha(Theming.outlineVariant, Theming.opacityHint)
}
