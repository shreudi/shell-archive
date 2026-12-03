pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Hub

// Available-widget chip grid, loaded via source URL inside BarSectionLayout's
// warm detail host. Self-contained (own ids, required-property delegates) so
// it loads safely through a Loader.
Rectangle {
    id: root

    // --- Public API ---
    property var availableWidgets: []
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property var _hubTone: effTone
    readonly property int innerPad: Theming.spacing

    // --- Signals ---
    signal widgetPicked(string id)

    // --- Bindings ---
    implicitHeight: availFlow.implicitHeight + root.innerPad * 2
    radius: Theming.radius
    color: root.effTone.row

    // Available widgets (wraps to new rows)
    Flow {
        id: availFlow

        anchors.fill: parent
        anchors.margins: root.innerPad
        spacing: Theming.spacingSm

        Repeater {
            model: root.availableWidgets

            delegate: MatusChip {
                required property var modelData

                iconName: modelData.icon
                text: modelData.name
                size: MatusChip.Size.S
                tone: root.effTone
                onClicked: root.widgetPicked(modelData.id)
            }
        }

        // Empty state
        MatusText {
            text: "No widgets available"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            size: Theming.fontSizeNormal
            visible: root.availableWidgets.length === 0
        }
    }
}
