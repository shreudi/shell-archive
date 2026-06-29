import qs.Core
import QtQuick

// Thin visual divider line. Uses outlineVariant at 1px.
// Override width/visible as needed for special cases.
Rectangle {
    width: parent.width
    height: 1
    color: Theming.outlineVariant
}
