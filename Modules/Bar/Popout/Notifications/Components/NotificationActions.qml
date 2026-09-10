pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

// Action button row built from notification actions array. Uses MatusButton
// with color overrides.
RowLayout {
    id: root

    // --- Public API ---
    property var notifData: null

    // !!: history snapshots carry no isCritical (undefined must not hit the bool property)
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color btnColor: isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.appearance.layerTransparency + 0.2) : Theming.withAlpha(Theming.secondaryContainer, MatusConfig.appearance.layerTransparency + 0.2)
    readonly property color labelColor: isCritical ? Theming.errorContainerOn : Theming.secondaryContainerOn

    signal invoked

    visible: notifData && notifData.actions && notifData.actions.length > 0
    spacing: Theming.spacingSm

    // Action buttons, one per notification action
    Repeater {
        model: root.notifData && root.notifData.actions ? root.notifData.actions : null

        MatusButton {
            required property var modelData

            Layout.fillWidth: true
            size: MatusButton.Size.XXS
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
