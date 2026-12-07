pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Section header for CC device lists ("Saved networks", "Available
// devices"), styled like the Hub's HubSectionHeader (small uppercase accent
// label), with optional tap-to-rescan click handling.
Item {
    id: root

    // --- Public API ---
    property string label: ""
    property bool interactive: false

    signal clicked

    // Width binding covers positioner parents; Layout parents override it
    // via fillWidth below — attached Layout.* properties are ignored by
    // positioners.
    width: parent ? parent.width : 0
    implicitHeight: 30 * Theming.paddingMultiplier
    Layout.fillWidth: true

    MatusText {
        anchors.top: parent.top
        anchors.topMargin: Theming.spacingSm
        anchors.left: parent.left
        anchors.leftMargin: Theming.spacingSm
        text: root.label
        color: Theming.primary
        size: Math.round(12 * Theming.fontMultiplier)
        weight: MatusText.Weight.DemiBold
        opacity: 0.9
        font.capitalization: Font.AllUppercase
    }

    // Rescan affordance for interactive headers
    MatusIcon {
        visible: root.interactive
        anchors.right: parent.right
        anchors.rightMargin: Theming.spacingSm
        anchors.top: parent.top
        anchors.topMargin: Theming.spacingSm
        text: "refresh"
        color: Theming.primary
        font.pixelSize: Theming.iconSizeSm
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.interactive
        onClicked: root.clicked()
    }
}
