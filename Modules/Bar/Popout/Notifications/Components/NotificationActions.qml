pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

// Action button row built from notification actions array. Uses MatusButton
// with color overrides so action buttons share styling with the dismiss button.
// Buttons flex to fill the available width equally (1 button = full row,
// 2+ = equal split with spacing between).
RowLayout {
    id: root

    // --- Public API ---
    property var notifData: null

    // --- Computed Colors (exposed so dismiss button can match) ---
    // !!: history snapshots carry no isCritical (undefined must not hit the bool property)
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color btnColor: isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.layerTransparency + 0.2) : Theming.withAlpha(Theming.secondaryContainer, MatusConfig.layerTransparency + 0.2)
    readonly property color labelColor: isCritical ? Theming.errorContainerOn : Theming.secondaryContainerOn

    // Emitted when a notification action button is clicked (after action.invoke()).
    signal invoked

    visible: notifData && notifData.actions && notifData.actions.length > 0
    spacing: Theming.spacingSm

    // Action buttons, one per notification action
    Repeater {
        model: root.notifData && root.notifData.actions ? root.notifData.actions : null

        MatusButton {
            required property var modelData

            Layout.fillWidth: true
            size: MatusButton.Size.XS
            showIcon: false
            text: modelData ? modelData.text : ""
            textAlignment: Text.AlignHCenter
            customColor: root.btnColor
            customTextColor: root.labelColor
            onClicked: {
                if (modelData) {
                    modelData.invoke();
                    root.invoked();
                }
            }
        }
    }
}
