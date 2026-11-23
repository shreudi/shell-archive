pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Visual
import qs.Modules.Hub

// Section title above a group of rows. Uses Text padding instead of Layout
// margins so spacing works inside both positioner (Column) sections and
// Layout parents — attached Layout.* properties are ignored by positioners.
MatusText {
    id: root

    // --- Public API ---
    property bool first: false
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property var _hubTone: effTone

    // --- Layout & Geometry ---
    // Width binding covers positioner parents; Layout parents override it
    // via fillWidth below.
    width: parent ? parent.width : implicitWidth
    topPadding: first ? 0 : Math.round(16 * Theming.paddingMultiplier) - (parent && parent.spacing !== undefined ? parent.spacing : 0)
    bottomPadding: Math.round(4 * Theming.paddingMultiplier)
    leftPadding: Math.round(4 * Theming.paddingMultiplier)
    Layout.fillWidth: true

    // --- Bindings ---
    color: root.effTone.acc
    size: Theming.fontSizeNormal
    weight: MatusText.Weight.DemiBold
}
