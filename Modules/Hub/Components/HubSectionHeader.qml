pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Section title above a group of rows. Uses Text padding instead of Layout
// margins so spacing works inside both positioner (Column) sections and
// Layout parents — attached Layout.* properties are ignored by positioners.
Text {
    id: root

    // --- Public API ---
    property bool first: false

    // --- Layout & Geometry ---
    // Width binding covers positioner parents; Layout parents override it
    // via fillWidth below.
    width: parent ? parent.width : implicitWidth
    topPadding: first ? 0 : Math.round(16 * Theming.spacingMultiplier) - (parent && parent.spacing !== undefined ? parent.spacing : 0)
    bottomPadding: Math.round(4 * Theming.spacingMultiplier)
    leftPadding: Math.round(4 * Theming.spacingMultiplier)
    Layout.fillWidth: true

    // --- Bindings ---
    color: Theming.primary
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSizeNormal
    font.variableAxes: Theming.fontAxesDemiBold
}
